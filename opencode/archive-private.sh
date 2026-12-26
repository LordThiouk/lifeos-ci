#!/usr/bin/env bash
# Archive complète d'un run dans le dépôt cible : rapports, journaux internes de tous les
# sous-agents, sortie des tests, journaux privés des étapes (public-log.sh).
#
#   printf '%s\n' "$JETON" | archive-private.sh --repo NOM --job JOB --run ID [--attempt N]
#       --tools DIR [--source NOM=CHEMIN ...] [--meta CHAMP=VALEUR ...] [--remote URL]
#       [--private true|false]
#
# - tout passe par redact-log.sh, sans exception ;
# - dépôt privé et gitleaks propre : en clair sur fullrun-logs/<job>-<run>-internal ;
# - dépôt privé, lignes signalées par gitleaks : elles sont masquées et le tout est rescanné ;
#   une alerte sur une ligne ne rend plus tout le run illisible ;
# - dépôt public, visibilité inconnue, gitleaks absent, en panne ou encore rouge : même
#   branche, mais chiffré (age), avec la cause dans CAUSE.txt ;
# - code non nul si rien n'a pu être conservé. Le jeton arrive sur stdin, jamais en argument.
# Sortie : une ligne `archive=<clair|chiffre> fichiers=<n> masquages=<n> cause=<mot>`, sans nom
# ni contenu. Causes : aucune, depot-non-prive, gitleaks-absent, gitleaks-panne, secret-probable.
set +x
set -uo pipefail
die() { printf 'archive-private: %s\n' "$1" >&2; exit "${2:-2}"; }

repo="" job="" run="" attempt=1 tools="" remote="" private="false" key=/dev/null
declare -a sources=() metas=()
while [ "$#" -gt 0 ]; do
  case "$1" in
    --repo) repo="${2-}" ;;
    --job) job="${2-}" ;;
    --run) run="${2-}" ;;
    --attempt) attempt="${2-}" ;;
    --tools) tools="${2-}" ;;
    --remote) remote="${2-}" ;;
    --private) private="${2-}" ;;
    --key-file) key="${2-}" ;;
    --source) sources+=("${2-}") ;;
    --meta) metas+=("${2-}") ;;
    *) die "option inconnue" ;;
  esac
  shift 2 || die "valeur manquante"
done
IFS= read -r TOKEN || true
exec 0</dev/null
[[ "$repo" =~ ^[A-Za-z0-9._-]+$ && "$repo" != *..* ]] || die "dépôt invalide"
[[ "$job" =~ ^[A-Za-z0-9][A-Za-z0-9._-]{0,63}$ ]] || die "job invalide"
[[ "$run" =~ ^[0-9]{1,20}$ && "$attempt" =~ ^[0-9]{1,3}$ ]] || die "run invalide"
[ -f "$tools/opencode/redact-log.sh" ] || die "outils absents"

work=$(mktemp -d) || die "dossier de travail impossible" 3
trap 'rm -rf "$work"' EXIT
arc="$work/archive"
mkdir -p "$arc"

safe() { printf '%s' "$1" | tr -c 'A-Za-z0-9._/-' '_' | sed 's#\.\.#_#g; s#^/*##'; }
count=0 lost=0
add() { # <fichier> <chemin dans l'archive>
  local dst
  dst="$arc/$(safe "$2")"
  [ -s "$1" ] || return 0
  mkdir -p "$(dirname "$dst")"
  # Plafond large : c'est la seule copie. Une coupe éventuelle est écrite en tête du fichier.
  if OC_ISA_KEY_FILE="$key" OC_LOG_MAX="${ARCHIVE_MAX:-40000000}" \
       bash "$tools/opencode/redact-log.sh" "$1" "$dst" 2>/dev/null; then
    count=$((count + 1))
  else
    rm -f "$dst"
    lost=$((lost + 1))
  fi
}
for s in "${sources[@]+"${sources[@]}"}"; do
  name="${s%%=*}" path="${s#*=}"
  if [ -L "$path" ]; then continue; fi
  if [ -d "$path" ]; then
    while IFS= read -r -d '' f; do add "$f" "$name/${f#"$path"/}"; done \
      < <(find "$path" -type f -print0 2>/dev/null | sort -z)
  elif [ -f "$path" ]; then
    add "$path" "$name"
  fi
done
[ "$count" -gt 0 ] || die "rien à archiver" 4

mode=clair cause=aucune
notes="$work/masquages.txt"
: > "$notes"
gl="$tools/opencode/gitleaks"
# 0 = propre, 42 = trouvaille, autre = contrôle en panne ou trop long.
scan() {
  rm -f "$work/gitleaks.json"
  timeout -k 5 180 "$gl" dir --no-banner --redact --exit-code 42 \
    --report-format json --report-path "$work/gitleaks.json" "$arc" >/dev/null 2>&1
}
encrypt_for() { mode=chiffre; cause="$1"; }
if [ "$private" != true ]; then
  encrypt_for depot-non-prive
elif [ ! -x "$gl" ]; then
  encrypt_for gitleaks-absent
else
  # Masquer une ligne peut en découvrir une autre : trois passages, puis on chiffre.
  for _ in 1 2 3; do
    scan; rc=$?
    [ "$rc" -eq 42 ] || break
    python3 -I "$(dirname "${BASH_SOURCE[0]}")/mask-findings.py" "$arc" "$work/gitleaks.json" "$notes" \
      2>/dev/null || break
  done
fi
masked=$(wc -l < "$notes" | tr -d ' ')

{
  printf 'job=%s\nrun=%s\ntentative=%s\nfichiers=%s\nmasquage_impossible=%s\n' \
    "$job" "$run" "$attempt" "$count" "$lost"
  for m in "${metas[@]+"${metas[@]}"}"; do printf '%s\n' "$m" | tr -d '\r' | head -n 1; done
  if [ "$masked" -gt 0 ]; then printf '\nlignes masquées (règle, fichier:ligne) :\n'; cat "$notes"; fi
  echo
  ( cd "$arc" && find . -type f ! -name MANIFESTE.txt -print0 | sort -z | xargs -0 sha256sum )
} > "$arc/MANIFESTE.txt"

# Dernier mot à gitleaks, manifeste compris : jamais en clair sans un passage propre.
if [ "$mode" = clair ]; then
  scan; rc=$?
  case "$rc" in
    0) ;;
    42) encrypt_for secret-probable ;;
    *) encrypt_for gitleaks-panne ;;
  esac
fi
src="$arc"
if [ "$mode" = chiffre ]; then
  rcp="${OC_LOG_RECIPIENT:-$(tr -d ' \t\r\n' < "$tools/opencode/log-recipient.txt" 2>/dev/null)}"
  [[ "$rcp" =~ ^age1[0-9a-z]{20,}$ ]] || die "destinataire age absent" 5
  command -v age >/dev/null 2>&1 || die "age absent" 5
  mkdir -p "$work/enc"
  tar -C "$arc" -czf - . 2>/dev/null | age -r "$rcp" -o "$work/enc/archive.tar.gz.age" \
    || die "chiffrement impossible" 5
  # Lisible sans clé : pourquoi c'est chiffré. Le détail n'est donné qu'au dépôt privé.
  {
    printf 'cause=%s\n' "$cause"
    if [ "$private" = true ] && [ "$cause" = secret-probable ]; then
      jq -r '.[] | "\(.RuleID) ligne \(.StartLine)"' "$work/gitleaks.json" 2>/dev/null | sort | uniq -c
    fi
  } > "$work/enc/CAUSE.txt"
  # Lisible sans clé aussi : quel verdict porte ce run. Mêmes champs que la branche de verdict de
  # la cible, sans texte d'agent ; une signature peut ainsi le relire (sign-max-close.sh).
  {
    printf 'run=%s\n' "$run"
    for m in "${metas[@]+"${metas[@]}"}"; do
      case "$m" in
        agent=*|etape=*|feature=*|branche=*|isa=*|statut=*|verdict=*|sha=*)
          printf '%s\n' "$m" | tr -d '\r' | head -n 1 | tr -cd 'A-Za-z0-9._/+=\n-' ;;
      esac
    done
  } > "$work/enc/RUN.txt"
  src="$work/enc"
fi

branch="fullrun-logs/${job}-${run}-internal"
[ "$attempt" -le 1 ] || branch+="-a$attempt"
push=("$tools/opencode/internal-logs.sh" push --archive "$src" --repo "$repo" --job "$job"
      --run "$run" --branch "$branch" --token-stdin)
[ -z "$remote" ] || push+=(--remote "$remote")
printf '%s\n' "$TOKEN" | bash "${push[@]}" >&2 || die "envoi impossible" 6
printf 'archive=%s fichiers=%s masquages=%s cause=%s\n' "$mode" "$count" "$masked" "$cause"
