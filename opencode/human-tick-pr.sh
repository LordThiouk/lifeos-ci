#!/usr/bin/env bash
# human-tick-pr.sh — parse /human-tick, candidats [scope:human], coche ISATool, preuve PR.
#
# Sous-commandes :
#   authorize <acteur> [<triggering_actor>]
#       Exit 0 si LordThiouk (acteur ET triggering_actor si fourni), sinon 10.
#   parse-comment
#       Lit le corps du commentaire sur stdin. Écrit sur stdout :
#         isa_path=<chemin relatif .md ou vide>
#         iscs=<ISC-… séparés par espaces>
#       Exit 1 si forme invalide.
#   candidates <isa.md>
#       Liste les ISC ouvertes marquées [scope:human] (une par ligne).
#       Ne modifie JAMAIS le fichier ; n'ajoute jamais [scope:human].
#   evidence --pr <n> --sha <sha> --run-url <url> [--extra "…"]
#       Construit une preuve ≥ 20 car. (une ligne, sans guillemet double).
#   tick --isa <isa.md> --isc <ISC-…> --evidence "…" [--by "…"] [--isatool <chemin>]
#       human-tick puis human-verify via ISATool.ts. Codes ISATool transmis.
#   comment-body --status <ok|refuse> --isc <id|-> --sha <sha> --run-url <url>
#                [--detail "…"] [--candidates "ISC-a ISC-b"]
#       Corps de commentaire PR (markdown) sur stdout.
#
# Jamais de secret affiché. Jamais d'écriture de [scope:human].
set -euo pipefail

AUTHORIZED_ACTOR="LordThiouk"
ISC_RE='^ISC-[A-Za-z0-9._-]{1,64}$'
ISA_PATH_RE='^[A-Za-z0-9._/-]+\.md$'

die() { echo "human-tick-pr: $*" >&2; exit 1; }
usage() {
  cat >&2 <<'USAGE'
usage: human-tick-pr.sh authorize <acteur> [<triggering_actor>]
       human-tick-pr.sh parse-comment          # stdin = corps commentaire
       human-tick-pr.sh candidates <isa.md>
       human-tick-pr.sh evidence --pr N --sha S --run-url U [--extra T]
       human-tick-pr.sh tick --isa P --isc I --evidence E [--by B] [--isatool T]
       human-tick-pr.sh comment-body --status ok|refuse --isc I --sha S --run-url U [opts]
USAGE
  exit 2
}

cmd_authorize() {
  local actor="${1-}" trig="${2-}"
  [ -n "$actor" ] || die "acteur requis"
  if [ "$actor" != "$AUTHORIZED_ACTOR" ]; then
    echo "refuse: auteur=$actor (attendu $AUTHORIZED_ACTOR)"
    return 10
  fi
  if [ -n "$trig" ] && [ "$trig" != "$AUTHORIZED_ACTOR" ]; then
    echo "refuse: triggering_actor=$trig (attendu $AUTHORIZED_ACTOR)"
    return 10
  fi
  echo "ok: auteur=$AUTHORIZED_ACTOR"
  return 0
}

# Parse : ^/human-tick\b [isa_path.md]? ISC-… …
cmd_parse_comment() {
  local body line rest tok isa="" iscs=()
  body=$(cat)
  # Première ligne non vide (ignore CR)
  line=$(printf '%s' "$body" | tr -d '\r' | awk 'NF{print; exit}')
  [[ "$line" =~ ^/human-tick([[:space:]]|$) ]] || die "commentaire sans /human-tick ancré"
  rest="${line#/human-tick}"
  rest="${rest#"${rest%%[![:space:]]*}"}" # trim leading
  [ -n "$rest" ] || die "aucune ISC après /human-tick"

  # shellcheck disable=SC2086
  for tok in $rest; do
    if [[ "$tok" =~ $ISA_PATH_RE && "$tok" != *..* && "$tok" != /* ]]; then
      [ -z "$isa" ] || die "deux chemins ISA dans le commentaire"
      isa="$tok"
      continue
    fi
    [[ "$tok" =~ $ISC_RE ]] || die "jeton invalide (ISC ou chemin .md attendu) : $tok"
    iscs+=("$tok")
  done
  [ "${#iscs[@]}" -ge 1 ] || die "aucune ISC valide"
  printf 'isa_path=%s\n' "$isa"
  printf 'iscs=%s\n' "${iscs[*]}"
}

# Candidats : lignes - [ ] ISC-… contenant [scope:human …] (ligne ou titre ### précédent).
cmd_candidates() {
  local isa="${1-}"
  if [ -z "$isa" ] || [ ! -f "$isa" ]; then
    die "ISA introuvable : ${isa:-<vide>}"
  fi
  # Awk : suit le dernier titre ### ; une claim ouverte est candidate si sa ligne
  # ou le titre du bloc porte un marqueur [scope:human …] valide (raison ≥ 3 car.).
  awk '
    BEGIN { block_human=0 }
    /^```|^~~~/ { fence = !fence; next }
    fence { next }
    /^###[[:space:]]/ {
      block_human = ($0 ~ /\[scope:[[:space:]]*[Hh][Uu][Mm][Aa][Nn][[:space:]]*[—–-]/)
      next
    }
    /^#{1,2}[[:space:]]/ { block_human=0; next }
    /^- \[[ ]\] / {
      line=$0
      if (match(line, /ISC-[A-Za-z0-9._-]{1,64}/)) {
        id = substr(line, RSTART, RLENGTH)
        own = (line ~ /\[scope:[[:space:]]*[Hh][Uu][Mm][Aa][Nn][[:space:]]*[—–-]/)
        if (own || block_human) print id
      }
    }
  ' "$isa"
}

cmd_evidence() {
  local pr="" sha="" run_url="" extra=""
  while [ $# -gt 0 ]; do
    case "$1" in
      --pr) pr="${2-}"; shift 2 ;;
      --sha) sha="${2-}"; shift 2 ;;
      --run-url) run_url="${2-}"; shift 2 ;;
      --extra) extra="${2-}"; shift 2 ;;
      *) die "option inconnue evidence : $1" ;;
    esac
  done
  if [ -z "$pr" ] || [ -z "$sha" ] || [ -z "$run_url" ]; then
    die "evidence : --pr --sha --run-url requis"
  fi
  [[ "$pr" =~ ^[0-9]+$ ]] || die "pr invalide"
  [[ "$sha" =~ ^[0-9a-fA-F]{7,40}$ ]] || die "sha invalide"
  [[ "$run_url" != *$'\n'* && "$run_url" != *'"'* ]] || die "run-url invalide"
  [[ "$extra" != *$'\n'* && "$extra" != *'"'* ]] || die "extra invalide"
  local ev="PR#${pr} SHA ${sha} run ${run_url}"
  [ -n "$extra" ] && ev="${ev} — ${extra}"
  [ "${#ev}" -ge 20 ] || die "evidence trop courte"
  printf '%s\n' "$ev"
}

cmd_tick() {
  local isa="" isc="" evidence="" by="Papa Diop human-tick CI" isatool=""
  while [ $# -gt 0 ]; do
    case "$1" in
      --isa) isa="${2-}"; shift 2 ;;
      --isc) isc="${2-}"; shift 2 ;;
      --evidence) evidence="${2-}"; shift 2 ;;
      --by) by="${2-}"; shift 2 ;;
      --isatool) isatool="${2-}"; shift 2 ;;
      *) die "option inconnue tick : $1" ;;
    esac
  done
  if [ -z "$isa" ] || [ ! -f "$isa" ]; then
    die "ISA introuvable"
  fi
  [[ "$isc" =~ $ISC_RE ]] || die "isc invalide"
  [ -n "$evidence" ] || die "evidence requise"
  [[ "$evidence" != *$'\n'* && "$evidence" != *'"'* ]] || die "evidence invalide (une ligne, sans \")"
  if [ -z "$isatool" ]; then
    if [ -n "${LIFEOS_ISATOOL:-}" ]; then
      isatool="$LIFEOS_ISATOOL"
    elif [ -f "${GITHUB_WORKSPACE:-}/lifeos/LIFEOS/TOOLS/ISATool.ts" ]; then
      isatool="${GITHUB_WORKSPACE}/lifeos/LIFEOS/TOOLS/ISATool.ts"
    else
      die "ISATool.ts introuvable (passe --isatool ou LIFEOS_ISATOOL)"
    fi
  fi
  [ -f "$isatool" ] || die "ISATool absent : $isatool"
  command -v bun >/dev/null 2>&1 || die "bun requis"
  # Clé : ISATool lit ISA_STAMP_KEY dans l'env (exit 3 si absente/invalide).
  bun "$isatool" human-tick "$isa" --isc "$isc" --evidence "$evidence" --by "$by"
  bun "$isatool" human-verify "$isa" --isc "$isc"
}

cmd_comment_body() {
  local status="" isc="" sha="" run_url="" detail="" candidates=""
  while [ $# -gt 0 ]; do
    case "$1" in
      --status) status="${2-}"; shift 2 ;;
      --isc) isc="${2-}"; shift 2 ;;
      --sha) sha="${2-}"; shift 2 ;;
      --run-url) run_url="${2-}"; shift 2 ;;
      --detail) detail="${2-}"; shift 2 ;;
      --candidates) candidates="${2-}"; shift 2 ;;
      *) die "option inconnue comment-body : $1" ;;
    esac
  done
  if [ -z "$status" ] || [ -z "$sha" ] || [ -z "$run_url" ]; then
    die "comment-body : --status --sha --run-url requis"
  fi
  case "$status" in ok|refuse) ;; *) die "status invalide" ;; esac

  echo "## /human-tick"
  echo
  if [ "$status" = "ok" ]; then
    echo "**Accepté** — case \`${isc}\` cochée via ISATool \`human-tick\` + \`human-verify\`."
  else
    echo "**Refus** — aucune coche appliquée${isc:+ pour \`$isc\`}."
  fi
  echo
  echo "| Champ | Valeur |"
  echo "| --- | --- |"
  echo "| Case | \`${isc:-(n/a)}\` |"
  echo "| SHA | \`${sha}\` |"
  echo "| Run | ${run_url} |"
  if [ -n "$detail" ]; then
    echo
    echo "$detail"
  fi
  if [ -n "$candidates" ]; then
    echo
    echo "Candidats \`[scope:human]\` ouverts (liste seule, jamais auto-marqués) : \`${candidates}\`"
  fi
}

main() {
  local cmd="${1-}"
  [ -n "$cmd" ] || usage
  shift || true
  case "$cmd" in
    authorize) cmd_authorize "$@" ;;
    parse-comment) cmd_parse_comment "$@" ;;
    candidates) cmd_candidates "$@" ;;
    evidence) cmd_evidence "$@" ;;
    tick) cmd_tick "$@" ;;
    comment-body) cmd_comment_body "$@" ;;
    -h|--help|help) usage ;;
    *) usage ;;
  esac
}

main "$@"
