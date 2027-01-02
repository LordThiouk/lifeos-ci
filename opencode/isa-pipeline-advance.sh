#!/usr/bin/env bash
# Chaînage auto assembleur ISA (lots P2–P3) — re-dispatch isa-pipeline.yml via CI_TOKEN.
#
#   isa-pipeline-advance.sh should-advance --status S --next-step N
#   isa-pipeline-advance.sh successor --step S
#   isa-pipeline-advance.sh check-stop-after --step S --stop-after X
#   isa-pipeline-advance.sh apply-stop-after --step S --successor N --stop-after X
#   isa-pipeline-advance.sh normalize-features --features CSV
#   isa-pipeline-advance.sh may-auto-escalate --to STEP [--features CSV] [--isa-features CSV]
#   isa-pipeline-advance.sh retry-cap --state FILE --feature F [--max N] [--record]
#   isa-pipeline-advance.sh dispatch \
#     --repo OWNER/NAME --ref REF \
#     --target-repo R --branch B --isa-path I --job-name J \
#     [--pr-number N] [--max-parallel N] [--timeout-minutes N] \
#     [--next-step N] [--step-status S] [--prompt-path P] [--hf-corpus F] [--corpus-repo R] [--uv-project D] \
#     [--features CSV] [--stop-after X] [--dry-run]
#
# Règles :
#   - avance seulement si status=ok et next_step ∉ {pause-human,done,error,stop-*}
#   - jamais -f model
#   - features du parent propagées telles quelles (normalisées) au re-dispatch
#   - run features limité : jamais d'auto max/close-prep (sauf couverture ISA entière)
#   - features vide = ISA entière (comportement historique)
#   - features invalides : fail-closed (exit 2)
#   - stop_after : étape visée atteinte → pause-human ; inconnue ou dépassée → exit 2
#   - retry BLOCK / feature : max 2 (défaut) puis pause
#   - 0 min produit : tout tourne dans lifeos-ci (ce script ne clone pas le produit)
#   - successor : carte nominale vera→…→close-prep (routeur réel peut surcharger)
#
# GH_BIN (défaut gh) injecte un mock en tests. Aucun secret affiché.
set -euo pipefail

PROG=${0##*/}
DEFAULT_MAX_RETRIES=2
DEFAULT_MAX_PARALLEL=2
DEFAULT_TIMEOUT_MINUTES=28

die() { printf '%s: %s\n' "$PROG" "$*" >&2; exit 2; }
usage() {
  sed -n '2,31p' "$0" | sed 's/^# \{0,1\}//' >&2
  exit 2
}

# Token feature : F<n> ou F<n>.<m>, groupes F1+F2 autorisés. Refuse le reste (fail-closed).
# Écrit une ligne par id atomique (expand des « + », comme isa-features feature_set).
normalize_feature_token() {
  local f=${1-} part
  local -a parts=()
  f=${f^^}
  f=${f//[[:space:]]/}
  [ -n "$f" ] || return 1
  printf '%s' "$f" | grep -Eq '^F[0-9]+(\.[0-9]+)?(\+F[0-9]+(\.[0-9]+)?)*$' || return 1
  IFS='+' read -r -a parts <<< "$f"
  for part in "${parts[@]}"; do
    [ -n "$part" ] || continue
    printf '%s\n' "$part"
  done
}

# CSV → CSV normalisé (expand +, tri unique). Vide → ligne vide. Invalide → die.
normalize_features_csv() {
  local raw=${1-} t norm norm_lines rc
  local -a out=()
  raw=${raw//,/ }
  for t in $raw; do
    [ -n "$t" ] || continue
    # normalize_feature_token peut écrire plusieurs lignes (groupe F1+F2).
    set +e
    norm_lines=$(normalize_feature_token "$t")
    rc=$?
    set -e
    [ "$rc" -eq 0 ] || die "features invalide : $t"
    while IFS= read -r norm; do
      [ -n "$norm" ] || continue
      out+=("$norm")
    done <<< "$norm_lines"
  done
  if [ "${#out[@]}" -eq 0 ]; then
    printf '\n'
    return 0
  fi
  printf '%s\n' "${out[@]}" | awk 'NF && !seen[$0]++' | LC_ALL=C sort | paste -sd, -
}

gh_bin() { printf '%s' "${GH_BIN:-gh}"; }

# should-advance → exit 0 oui, 1 non (stdout : yes|no + raison)
cmd_should_advance() {
  local status="" next=""
  while [ $# -gt 0 ]; do
    case "$1" in
      --status) status=${2-}; shift 2 ;;
      --next-step) next=${2-}; shift 2 ;;
      -h|--help) usage ;;
      *) die "should-advance : option inconnue : $1" ;;
    esac
  done
  [ -n "$status" ] || die "should-advance : --status requis"
  [ -n "$next" ] || die "should-advance : --next-step requis"

  case "$status" in
    ok) ;;
    timeout|quota|limit|oom|error|refuse|"")
      printf 'no reason=status:%s\n' "${status:-empty}"
      return 1
      ;;
    *)
      printf 'no reason=status:%s\n' "$status"
      return 1
      ;;
  esac

  case "$next" in
    pause-human|done|error|stop-quota|stop-retry-cap|stop-timeout|stop-oom)
      printf 'no reason=next_step:%s\n' "$next"
      return 1
      ;;
    vera|serena|build-parallel|verify-parallel|max-parallel|max-global|close-prep)
      printf 'yes reason=ok\n'
      return 0
      ;;
    *)
      printf 'no reason=next_step_unknown:%s\n' "$next"
      return 1
      ;;
  esac
}

# retry-cap : lit/écrit .features[F].retries dans l'état JSON.
# Sans --record : exit 0 si retries < max, 1 si plafond atteint (stdout remaining|pause).
# Avec --record : incrémente puis même verdict.
cmd_retry_cap() {
  local state="" feature="" max=$DEFAULT_MAX_RETRIES record=0
  while [ $# -gt 0 ]; do
    case "$1" in
      --state) state=${2-}; shift 2 ;;
      --feature) feature=${2-}; shift 2 ;;
      --max) max=${2-}; shift 2 ;;
      --record) record=1; shift ;;
      -h|--help) usage ;;
      *) die "retry-cap : option inconnue : $1" ;;
    esac
  done
  [ -n "$state" ] || die "retry-cap : --state fichier requis"
  [ -f "$state" ] || die "retry-cap : --state fichier requis"
  [ -n "$feature" ] || die "retry-cap : --feature requis"
  [[ "$max" =~ ^[0-9]+$ && "$max" -ge 1 ]] || die "retry-cap : --max invalide"
  command -v jq >/dev/null 2>&1 || die "jq requis"

  local cur
  cur=$(jq -r --arg f "$feature" '.features[$f].retries // 0' "$state")
  [[ "$cur" =~ ^[0-9]+$ ]] || cur=0

  if [ "$record" -eq 1 ]; then
    cur=$((cur + 1))
    local tmp
    tmp=$(mktemp)
    jq --arg f "$feature" --argjson n "$cur" '
      .features = (.features // {})
      | .features[$f] = ((.features[$f] // {}) + {retries: $n})
    ' "$state" > "$tmp"
    mv "$tmp" "$state"
  fi

  if [ "$cur" -ge "$max" ]; then
    printf 'pause retries=%s max=%s\n' "$cur" "$max"
    return 1
  fi
  printf 'continue retries=%s remaining=%s\n' "$cur" "$((max - cur))"
  return 0
}

# Carte nominale P3 (vera→…→close-prep). Le routeur peut surcharger au run suivant.
cmd_successor() {
  local step=""
  while [ $# -gt 0 ]; do
    case "$1" in
      --step) step=${2-}; shift 2 ;;
      -h|--help) usage ;;
      *) die "successor : option inconnue : $1" ;;
    esac
  done
  [ -n "$step" ] || die "successor : --step requis"
  case "$step" in
    vera) printf 'serena\n' ;;
    serena) printf 'build-parallel\n' ;;
    build-parallel) printf 'verify-parallel\n' ;;
    verify-parallel) printf 'max-parallel\n' ;;
    max-parallel) printf 'max-global\n' ;;
    max-global) printf 'close-prep\n' ;;
    close-prep) printf 'done\n' ;;
    pause-human|done|error|stop-quota|stop-retry-cap|stop-timeout|stop-oom)
      printf '%s\n' "$step"
      ;;
    *) die "successor : étape inconnue : $step" ;;
  esac
}

# Rang d'une étape dans la chaîne nominale (stdout) ; exit 1 si ce n'est pas une étape d'arrêt.
chain_rank() {
  case "$1" in
    vera) printf '1' ;;
    serena) printf '2' ;;
    build-parallel) printf '3' ;;
    verify-parallel) printf '4' ;;
    max-parallel) printf '5' ;;
    max-global) printf '6' ;;
    *) return 1 ;;
  esac
}

# stop_after valable pour cette étape ? Vide = oui. Inconnu, ou placé avant l'étape
# courante (donc jamais atteint) → exit 2. Étapes hors chaîne (pause, done, stop-*) : sans effet.
cmd_check_stop_after() {
  local step="" stop="" rs rt
  while [ $# -gt 0 ]; do
    case "$1" in
      --step) step=${2-}; shift 2 ;;
      --stop-after) stop=${2-}; shift 2 ;;
      -h|--help) usage ;;
      *) die "check-stop-after : option inconnue : $1" ;;
    esac
  done
  [ -n "$step" ] || die "check-stop-after : --step requis"
  [ -n "$stop" ] || return 0
  rt=$(chain_rank "$stop") || die "stop_after inconnu : $stop"
  [ "$step" != close-prep ] || die "stop_after=$stop déjà dépassé par next_step=$step"
  rs=$(chain_rank "$step") || return 0
  [ "$rt" -ge "$rs" ] || die "stop_after=$stop déjà dépassé par next_step=$step"
}

# Successeur effectif : pause-human si l'étape courante est celle de l'arrêt, sinon inchangé.
cmd_apply_stop_after() {
  local step="" succ="" stop=""
  while [ $# -gt 0 ]; do
    case "$1" in
      --step) step=${2-}; shift 2 ;;
      --successor) succ=${2-}; shift 2 ;;
      --stop-after) stop=${2-}; shift 2 ;;
      -h|--help) usage ;;
      *) die "apply-stop-after : option inconnue : $1" ;;
    esac
  done
  [ -n "$step" ] && [ -n "$succ" ] || die "apply-stop-after : --step et --successor requis"
  if [ -n "$stop" ] && [ "$step" = "$stop" ]; then
    printf 'pause-human\n'
  else
    printf '%s\n' "$succ"
  fi
}

# Normalise / valide une CSV features (stdout). Vide OK. Invalide → exit 2.
cmd_normalize_features() {
  local features=""
  while [ $# -gt 0 ]; do
    case "$1" in
      --features) features=${2-}; shift 2 ;;
      -h|--help) usage ;;
      *) die "normalize-features : option inconnue : $1" ;;
    esac
  done
  normalize_features_csv "$features"
}

# Couverture ISA entière ?
# - features vide → oui (découverte ISA historique)
# - sinon, chaque id de --isa-features doit être présent dans --features
features_cover_all() {
  local features_csv=$1 isa_csv=$2
  local f i
  local -A have=()
  local -a _have=() _want=()
  IFS=',' read -r -a _have <<< "$features_csv"
  for f in "${_have[@]}"; do
    [ -n "$f" ] || continue
    have["$f"]=1
  done
  IFS=',' read -r -a _want <<< "$isa_csv"
  local any=0
  for i in "${_want[@]}"; do
    [ -n "$i" ] || continue
    any=1
    [ -n "${have[$i]+x}" ] || return 1
  done
  [ "$any" -eq 1 ] || return 1
  return 0
}

# Auto max / close-prep uniquement si features vide (ISA entière) OU couverture totale.
# Exit 0 = yes, 1 = no. stdout : yes|no reason=…
cmd_may_auto_escalate() {
  local to="" features="" isa_features=""
  while [ $# -gt 0 ]; do
    case "$1" in
      --to) to=${2-}; shift 2 ;;
      --features) features=${2-}; shift 2 ;;
      --isa-features) isa_features=${2-}; shift 2 ;;
      -h|--help) usage ;;
      *) die "may-auto-escalate : option inconnue : $1" ;;
    esac
  done
  [ -n "$to" ] || die "may-auto-escalate : --to requis"

  local feat_norm isa_norm
  feat_norm=$(normalize_features_csv "$features")
  isa_norm=$(normalize_features_csv "$isa_features")

  case "$to" in
    max-parallel|max-global|close-prep) ;;
    *)
      printf 'yes reason=not_escalate_step:%s\n' "$to"
      return 0
      ;;
  esac

  if [ -z "$feat_norm" ]; then
    printf 'yes reason=full_isa\n'
    return 0
  fi

  if [ -n "$isa_norm" ] && features_cover_all "$feat_norm" "$isa_norm"; then
    printf 'yes reason=covers_all_features\n'
    return 0
  fi

  printf 'no reason=limited_features:%s\n' "$feat_norm"
  return 1
}

cmd_dispatch() {
  local repo="" ref="" target="" branch="" isa="" job="" pr=""
  local max_parallel=$DEFAULT_MAX_PARALLEL timeout_min=$DEFAULT_TIMEOUT_MINUTES
  local next_step="" step_status="" prompt_path="" features="" hf_corpus="" corpus_repo="" uv_project="" stop_after=""
  local dry=0
  while [ $# -gt 0 ]; do
    case "$1" in
      --repo) repo=${2-}; shift 2 ;;
      --ref) ref=${2-}; shift 2 ;;
      --target-repo) target=${2-}; shift 2 ;;
      --branch) branch=${2-}; shift 2 ;;
      --isa-path) isa=${2-}; shift 2 ;;
      --job-name) job=${2-}; shift 2 ;;
      --pr-number) pr=${2-}; shift 2 ;;
      --max-parallel) max_parallel=${2-}; shift 2 ;;
      --timeout-minutes) timeout_min=${2-}; shift 2 ;;
      --next-step) next_step=${2-}; shift 2 ;;
      --step-status) step_status=${2-}; shift 2 ;;
      --prompt-path) prompt_path=${2-}; shift 2 ;;
      --hf-corpus) hf_corpus=${2-}; shift 2 ;;
      --corpus-repo) corpus_repo=${2-}; shift 2 ;;
      --uv-project) uv_project=${2-}; shift 2 ;;
      --features) features=${2-}; shift 2 ;;
      --stop-after) stop_after=${2-}; shift 2 ;;
      --dry-run) dry=1; shift ;;
      -h|--help) usage ;;
      *) die "dispatch : option inconnue : $1" ;;
    esac
  done
  [ -n "$repo" ] || die "dispatch : --repo requis"
  [ -n "$ref" ] || die "dispatch : --ref requis"
  [ -n "$target" ] || die "dispatch : --target-repo requis"
  [ -n "$branch" ] || die "dispatch : --branch requis"
  [ -n "$isa" ] || die "dispatch : --isa-path requis"
  [ -n "$job" ] || die "dispatch : --job-name requis"
  [[ "$max_parallel" =~ ^[0-9]+$ ]] || die "dispatch : max_parallel invalide"
  [[ "$timeout_min" =~ ^[0-9]+$ ]] || die "dispatch : timeout_minutes invalide"

  local low=${branch,,}
  [[ "$low" != "main" && "$low" != "master" ]] || die "dispatch : branche interdite ($branch)"

  local features_norm=""
  if [ -n "$features" ]; then
    features_norm=$(normalize_features_csv "$features")
  fi

  # Jamais -f model (Papa / plan assembleur).
  local -a args=(
    workflow run isa-pipeline.yml
    --repo "$repo"
    --ref "$ref"
    -f "target_repo=$target"
    -f "branch=$branch"
    -f "isa_path=$isa"
    -f "job_name=$job"
    -f "max_parallel=$max_parallel"
    -f "timeout_minutes=$timeout_min"
  )
  if [ -n "$pr" ]; then
    args+=(-f "pr_number=$pr")
  fi
  if [ -n "$next_step" ]; then
    args+=(-f "next_step=$next_step")
  fi
  if [ -n "$step_status" ]; then
    args+=(-f "step_status=$step_status")
  fi
  if [ -n "$prompt_path" ]; then
    args+=(-f "prompt_path=$prompt_path")
  fi
  if [ -n "$features_norm" ]; then
    args+=(-f "features=$features_norm")
  fi
  # Corpus HF privé : propagé tel quel au lien suivant (sinon les probes réelles de l'étape
  # suivante perdraient le corpus). Vide = entrées absentes du dispatch, comportement inchangé.
  if [ -n "$hf_corpus" ]; then
    [[ "$hf_corpus" =~ ^[A-Za-z0-9._/-]+$ && "$hf_corpus" != /* && "$hf_corpus" != *..* ]] \
      || die "dispatch : hf_corpus invalide"
    args+=(-f "hf_corpus=$hf_corpus")
  fi
  if [ -n "$corpus_repo" ]; then
    [[ "$corpus_repo" =~ ^[A-Za-z0-9._-]+/[A-Za-z0-9._-]+$ ]] || die "dispatch : corpus_repo invalide"
    args+=(-f "corpus_repo=$corpus_repo")
  fi
  if [ -n "$uv_project" ]; then
    [[ "$uv_project" =~ ^[A-Za-z0-9._][A-Za-z0-9._/-]*$ && "$uv_project" != *..* ]] \
      || die "dispatch : uv_project invalide"
    args+=(-f "uv_project=$uv_project")
  fi
  if [ -n "$stop_after" ]; then
    cmd_check_stop_after --step "${next_step:-vera}" --stop-after "$stop_after"
    args+=(-f "stop_after=$stop_after")
  fi

  if [ "$dry" -eq 1 ]; then
    printf 'DRY'
    local a
    for a in "${args[@]}"; do printf ' %s' "$a"; done
    printf '\n'
    return 0
  fi

  local attempt=1 out
  while :; do
    if out=$("$(gh_bin)" "${args[@]}" 2>&1); then
      printf '%s\n' "$out"
      return 0
    fi
    printf '%s\n' "$out" >&2
    if ! printf '%s\n' "$out" | grep -Eq 'HTTP[[:space:]]*5[0-9][0-9]|status code[^0-9]*5[0-9][0-9]'; then
      echo "::error::dispatch isa-pipeline refusé (non 5xx)" >&2
      return 1
    fi
    if [ "$attempt" -ge 3 ]; then
      echo "::error::dispatch isa-pipeline toujours en 5xx après 3 tentatives" >&2
      return 1
    fi
    echo "HTTP 5xx : nouvelle tentative dans 30 s (${attempt}/3)" >&2
    sleep "${ISA_PIPELINE_DISPATCH_SLEEP:-30}"
    attempt=$((attempt + 1))
  done
}

cmd=${1-}
[ -n "$cmd" ] || usage
shift
case "$cmd" in
  should-advance) cmd_should_advance "$@" ;;
  successor) cmd_successor "$@" ;;
  check-stop-after) cmd_check_stop_after "$@" ;;
  apply-stop-after) cmd_apply_stop_after "$@" ;;
  normalize-features) cmd_normalize_features "$@" ;;
  may-auto-escalate) cmd_may_auto_escalate "$@" ;;
  retry-cap) cmd_retry_cap "$@" ;;
  dispatch) cmd_dispatch "$@" ;;
  -h|--help) usage ;;
  *) die "commande inconnue : $cmd (should-advance|successor|check-stop-after|apply-stop-after|normalize-features|may-auto-escalate|retry-cap|dispatch)" ;;
esac
