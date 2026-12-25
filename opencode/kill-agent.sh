#!/usr/bin/env bash
# Arrête tout ce qu'un agent a laissé tourner : boucles nohup, serveurs, tests lancés en fond.
# Sans cela, ces processus continuent pendant les tests finaux et peuvent les fausser.
#
# L'agent est lancé avec OC_AGENT_MARK=<marque> dans son environnement, dont tous ses
# processus héritent. Sont arrêtés : les processus qui portent cette marque, et leurs
# descendants même s'ils ont vidé leur environnement. Jamais de motif sur un nom : un
# processus du runner, d'un démon ou d'un autre run n'est jamais touché.
#
# Usage : kill-agent.sh --mark MARQUE [--grace N]
# Affiche le nombre de processus arrêtés. Code 1 si l'un d'eux survit.
set -euo pipefail

mark="" grace=5
while [ $# -gt 0 ]; do
  case "$1" in
    --mark) mark="${2-}"; shift 2 ;;
    --grace) grace="${2-}"; shift 2 ;;
    *) echo "kill-agent: option inconnue : $1" >&2; exit 2 ;;
  esac
done
[[ "$mark" =~ ^[A-Za-z0-9._/-]{8,200}$ ]] || { echo "kill-agent: --mark invalide" >&2; exit 2; }
[[ "$grace" =~ ^[0-9]{1,3}$ ]] || { echo "kill-agent: --grace invalide" >&2; exit 2; }

# Rend « pid début » : processus portant la marque, leurs descendants, et ceux déjà vus encore
# vivants (un descendant orphelin perd son lien de parenté quand son parent meurt). Jamais ce
# script, ses parents, ni un zombie ; le début évite de confondre un PID réattribué.
vus=""
residus() {
  MARK="$mark" SELF="$$" VUS="$vus" python3 -I - <<'PY'
import os

mark = ("OC_AGENT_MARK=" + os.environ["MARK"]).encode()
seen = {tuple(line.split()) for line in os.environ["VUS"].splitlines() if line}
parent, start, marked = {}, {}, set()
for name in os.listdir("/proc"):
    if not name.isdigit():
        continue
    try:
        with open("/proc/%s/stat" % name) as fh:
            stat = fh.read().rpartition(")")[2].split()
        if stat[0] in "ZX":
            continue
        parent[int(name)], start[int(name)] = int(stat[1]), stat[19]
        if (name, stat[19]) in seen:
            marked.add(int(name))
        with open("/proc/%s/environ" % name, "rb") as fh:
            if mark in fh.read().split(b"\0"):
                marked.add(int(name))
    except (OSError, ValueError):
        continue
keep, pid = {os.getpid()}, int(os.environ["SELF"])
while pid > 0 and pid not in keep:
    keep.add(pid)
    pid = parent.get(pid, 0)
found = set(marked)
while True:
    more = {p for p, up in parent.items() if up in found} - found
    if not more:
        break
    found |= more
print("\n".join("%d %s" % (p, start[p]) for p in sorted(found - keep)))
PY
}

envoyer() { # <signal> : 0 s'il reste des processus
  local pid liste
  liste=$(residus)
  [ -n "$liste" ] || return 1
  vus=$(printf '%s\n%s\n' "$vus" "$liste" | sed '/^$/d' | sort -u)
  while read -r pid _; do
    kill "-$1" "$pid" 2>/dev/null || true
  done <<< "$liste"
}

reste=0
if envoyer TERM; then
  reste=1
  fin=$((SECONDS + grace))
  while [ "$SECONDS" -lt "$fin" ]; do
    [ -n "$(residus)" ] || { reste=0; break; }
    sleep 0.2
  done
  # Plusieurs passes : un processus peut en créer un autre pendant l'arrêt.
  for _ in 1 2 3 4 5 6 7 8 9 10; do
    envoyer KILL || { reste=0; break; }
    reste=1
    sleep 0.2
  done
  [ -n "$(residus)" ] || reste=0
fi
printf '%s\n' "$vus" | grep -c . || true
exit "$reste"
