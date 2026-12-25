#!/usr/bin/env bash
# kill-agent.sh : tout ce que l'agent a laissé tourner s'arrête, et rien d'autre.
#   opencode/tests/kill-agent-test.sh
set -uo pipefail
here=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
# shellcheck source=opencode/tests/lib.sh
. "$here/tests/lib.sh"
K="$here/kill-agent.sh"
T=$(mktemp -d) || exit 1
M="$T/oc-agent"
voisins=()
# shellcheck disable=SC2329 # appelée par trap
fin() { bash "$K" --mark "$M" >/dev/null 2>&1; kill -KILL "${voisins[@]}" 2>/dev/null; rm -rf "${T:?}"; }
trap fin EXIT
vivant() { kill -0 "$1" 2>/dev/null && ! grep -q '^State:.Z' "/proc/$1/status" 2>/dev/null; }
attendre() { local i; for i in $(seq 50); do [ -s "$1" ] && return 0; sleep 0.1; done; ko "fichier absent : $1 ($i)"; }

[ "$(bash "$K" --mark "$M")" = 0 ] || ko "1 rien à arrêter : 0 attendu"
bash "$K" --mark "" >/dev/null 2>&1 && ko "1 une marque vide doit être refusée"
ok "rien à arrêter, marque vide refusée"

# Voisins : même programme, sans marque ou avec celle d'un autre run.
sleep 300 & voisins+=("$!")
OC_AGENT_MARK="$M-autre" sleep 300 & voisins+=("$!")

# L'agent factice s'en va en laissant : une boucle nohup, un démon setsid qui ignore TERM,
# et un enfant à l'environnement vidé dont le parent meurt en premier.
cat > "$T/agent.sh" <<S
nohup bash -c 'while :; do sleep 0.2; done' > /dev/null 2>&1 & echo \$! > "$T/boucle"
setsid bash -c 'trap "" TERM; echo \$\$ > "$T/demon"; while :; do sleep 0.2; done' > /dev/null 2>&1 &
bash -c 'env -i /bin/sleep 300 & echo \$! > "$T/vide"; wait' > /dev/null 2>&1 &
S
OC_AGENT_MARK="$M" bash "$T/agent.sh"
for f in boucle demon vide; do attendre "$T/$f"; vivant "$(cat "$T/$f")" || ko "2 banc : $f doit tourner"; done
n=$(bash "$K" --mark "$M" --grace 1) || ko "2 l'arrêt doit réussir"
[ "$n" -ge 4 ] || ko "2 au moins 4 processus attendus, obtenu $n"
for f in boucle demon vide; do vivant "$(cat "$T/$f")" && ko "2 $f a survécu"; done
ok "boucle, démon qui ignore TERM et enfant orphelin arrêtés ($n)"

for p in "${voisins[@]}"; do vivant "$p" || ko "3 un processus étranger a été arrêté"; done
[ "$(bash "$K" --mark "$M")" = 0 ] || ko "3 second passage : 0 attendu"
ok "processus sans marque ou d'un autre run intacts"
echo "PASS kill-agent : l'agent ne laisse rien derrière lui"
