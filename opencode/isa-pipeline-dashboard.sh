#!/usr/bin/env bash
# Tableau de bord unique PR produit (lot P1) — résumé + liens, jamais les revues complètes.
#
#   opencode/isa-pipeline-dashboard.sh render \
#     --isa I --state S --repo OWNER/NAME --pr N \
#     [--branch B] [--head-sha S] [--run-url U] [--next-step X] [--reason R] \
#     [--max-parallel N] [--lifeos-ci-repo OWNER/NAME] [--out F]
#
#   opencode/isa-pipeline-dashboard.sh upsert \
#     …mêmes options que render… [--dry-run]
#     → upsert un seul commentaire marqué <!-- isa-pipeline-dashboard:v1:<slug> -->
#
# Papa : 1 commentaire upsert ; liens seulement ; wake_pipeline=true dans le lien
# isa-human-tick du dash (opt-in) ; P5 hors périmètre (n'absorbe pas les revues).
# shellcheck disable=SC2015,SC2016  # markdown littéral avec `…` dans printf '%s'
set -euo pipefail

PROG=${0##*/}
HERE=$(cd "$(dirname "$0")" && pwd)
MARKER_PREFIX='<!-- isa-pipeline-dashboard:v1:'
DEFAULT_LIFEOS_CI='LordThiouk/lifeos-ci'
DEFAULT_MAX_PARALLEL=2

die() { printf '%s: %s\n' "$PROG" "$*" >&2; exit 2; }
usage() {
  sed -n '2,18p' "$0" | sed 's/^# \{0,1\}//' >&2
  exit 2
}

json_escape() {
  local s=${1-}
  s=${s//\\/\\\\}
  s=${s//\"/\\\"}
  s=${s//$'\n'/\\n}
  s=${s//$'\r'/\\r}
  s=${s//$'\t'/\\t}
  printf '%s' "$s"
}

require_jq() { command -v jq >/dev/null 2>&1 || die "jq requis"; }

isa_slug_of() {
  local isa=$1 base
  base=$(basename "$isa" .md)
  printf '%s' "$base" | tr -c 'A-Za-z0-9._-' '_' | sed 's/^_*//; s/_*$//; s/__*/_/g'
}

norm_status() {
  local s=${1-}
  s=${s^^}
  case "$s" in
    PASS|OK) printf 'PASS' ;;
    BLOCK|FAIL) printf 'BLOCK' ;;
    TIMEOUT) printf 'TIMEOUT' ;;
    QUOTA|LIMIT) printf 'QUOTA' ;;
    OOM) printf 'OOM' ;;
    DONE) printf 'DONE' ;;
    *) printf 'PENDING' ;;
  esac
}

state_get() {
  local file=$1 expr=$2 default=${3-}
  local v
  v=$(jq -r "$expr // empty" "$file" 2>/dev/null || true)
  if [ -z "$v" ] || [ "$v" = null ]; then printf '%s' "$default"; else printf '%s' "$v"; fi
}

cell() {
  norm_status "$(state_get "$1" ".features[\"$2\"].$3" PENDING)"
}

status_badge() {
  case "$1" in
    PASS) printf 'PASS' ;;
    BLOCK) printf 'BLOCK' ;;
    TIMEOUT) printf 'TIMEOUT' ;;
    QUOTA) printf 'QUOTA' ;;
    OOM) printf 'OOM' ;;
    DONE) printf 'DONE' ;;
    *) printf 'PENDING' ;;
  esac
}

# Lien « voir » vers un run ou la PR — jamais le corps de revue.
link_or_dash() {
  local url=${1-}
  if [ -n "$url" ]; then
    printf '[voir](%s)' "$url"
  else
    printf '—'
  fi
}

parse_common() {
  # Remplit variables globales via nameref-like : appelant set les locals avant.
  while [ "$#" -gt 0 ]; do
    case "$1" in
      --isa) ARG_ISA=$2; shift 2 ;;
      --state) ARG_STATE=$2; shift 2 ;;
      --repo) ARG_REPO=$2; shift 2 ;;
      --pr) ARG_PR=$2; shift 2 ;;
      --branch) ARG_BRANCH=$2; shift 2 ;;
      --head-sha) ARG_SHA=$2; shift 2 ;;
      --run-url) ARG_RUN=$2; shift 2 ;;
      --next-step) ARG_NEXT=$2; shift 2 ;;
      --reason) ARG_REASON=$2; shift 2 ;;
      --max-parallel) ARG_MAXP=$2; shift 2 ;;
      --lifeos-ci-repo) ARG_LIFEOS_CI=$2; shift 2 ;;
      --isa-rel) ARG_ISA_REL=$2; shift 2 ;;
      --out) ARG_OUT=$2; shift 2 ;;
      --dry-run) ARG_DRY=1; shift ;;
      *) die "option inconnue : $1" ;;
    esac
  done
}

cmd_render() {
  ARG_ISA="" ARG_STATE="" ARG_REPO="" ARG_PR="" ARG_BRANCH="" ARG_SHA="" \
    ARG_RUN="" ARG_NEXT="" ARG_REASON="" ARG_MAXP=$DEFAULT_MAX_PARALLEL \
    ARG_LIFEOS_CI=$DEFAULT_LIFEOS_CI ARG_ISA_REL="" ARG_OUT="" ARG_DRY=0
  parse_common "$@"
  [ -n "$ARG_ISA" ] && [ -f "$ARG_ISA" ] || die "render : --isa requis"
  [ -n "$ARG_STATE" ] && [ -f "$ARG_STATE" ] || die "render : --state requis"
  [ -n "$ARG_REPO" ] || die "render : --repo requis"
  [ -n "$ARG_PR" ] || die "render : --pr requis"
  require_jq
  case "${ARG_BRANCH:-}" in main|master) die "render : branche interdite" ;; esac

  local slug marker
  slug=$(isa_slug_of "$ARG_ISA")
  marker="${MARKER_PREFIX}${slug} -->"

  if [ -z "$ARG_SHA" ]; then
    ARG_SHA=$(state_get "$ARG_STATE" '.head_sha' "")
  fi
  if [ -z "$ARG_NEXT" ]; then
    ARG_NEXT=$(state_get "$ARG_STATE" '.next_step' '—')
  fi
  if [ -z "$ARG_REASON" ]; then
    ARG_REASON=$(state_get "$ARG_STATE" '.reason' '')
  fi
  if [ -z "$ARG_ISA_REL" ]; then
    ARG_ISA_REL=$(basename "$ARG_ISA")
  fi
  local phase
  phase=$(state_get "$ARG_STATE" '.phase' "$ARG_NEXT")

  local vera serena maxg
  vera=$(norm_status "$(state_get "$ARG_STATE" '.vera.status' PENDING)")
  serena=$(norm_status "$(state_get "$ARG_STATE" '.serena.status' PENDING)")
  maxg=$(norm_status "$(state_get "$ARG_STATE" '.max_global' PENDING)")

  local -a feats=()
  local f
  while IFS= read -r f; do
    [ -n "$f" ] || continue
    feats+=("$f")
  done < <("$HERE/isa-features.sh" list "$ARG_ISA" --json | jq -r '.features[].id')

  local humans
  humans=$("$HERE/human-tick-pr.sh" candidates "$ARG_ISA" 2>/dev/null || true)

  local tick_url
  tick_url=$(printf 'https://github.com/%s/actions/workflows/isa-human-tick.yml' "$ARG_LIFEOS_CI")

  local body
  body=$(
    {
      printf '%s\n' "$marker"
      printf '## ISA pipeline — tableau de bord\n\n'
      printf '| Champ | Valeur |\n| --- | --- |\n'
      printf '| Phase | `%s` |\n' "$phase"
      printf '| Prochaine action Papa | **`%s`** |\n' "$ARG_NEXT"
      if [ -n "$ARG_REASON" ]; then
        printf '| Raison | %s |\n' "$ARG_REASON"
      fi
      printf '| SHA | `%s` |\n' "${ARG_SHA:-—}"
      printf '| max_parallel | `%s` |\n' "$ARG_MAXP"
      printf '| Vera | `%s` |\n' "$(status_badge "$vera")"
      printf '| Serena | `%s` |\n' "$(status_badge "$serena")"
      printf '| Max global | `%s` |\n' "$(status_badge "$maxg")"
      if [ -n "$ARG_RUN" ]; then
        printf '| Run lifeos-ci | [ouvrir](%s) |\n' "$ARG_RUN"
      fi
      printf '\n### Features\n\n'
      printf '| Feature | Build | CR | Silas | Forge | Max | Liens |\n'
      printf '| --- | --- | --- | --- | --- | --- | --- |\n'
      for f in "${feats[@]}"; do
        local b cr si fo mx
        local lb lcr lsi lfo lmx
        b=$(cell "$ARG_STATE" "$f" build)
        cr=$(cell "$ARG_STATE" "$f" code_review)
        si=$(cell "$ARG_STATE" "$f" silas)
        fo=$(cell "$ARG_STATE" "$f" forge)
        mx=$(cell "$ARG_STATE" "$f" max)
        lb=$(state_get "$ARG_STATE" ".features[\"$f\"].links.build" "")
        lcr=$(state_get "$ARG_STATE" ".features[\"$f\"].links.code_review" "")
        lsi=$(state_get "$ARG_STATE" ".features[\"$f\"].links.silas" "")
        lfo=$(state_get "$ARG_STATE" ".features[\"$f\"].links.forge" "")
        lmx=$(state_get "$ARG_STATE" ".features[\"$f\"].links.max" "")
        printf '| `%s` | %s | %s | %s | %s | %s | B:%s CR:%s Si:%s Fo:%s Mx:%s |\n' \
          "$f" \
          "$(status_badge "$b")" "$(status_badge "$cr")" "$(status_badge "$si")" \
          "$(status_badge "$fo")" "$(status_badge "$mx")" \
          "$(link_or_dash "$lb")" "$(link_or_dash "$lcr")" "$(link_or_dash "$lsi")" \
          "$(link_or_dash "$lfo")" "$(link_or_dash "$lmx")"
      done

      printf '\n### Cases `[scope:human]` ouvertes\n\n'
      if [ -z "$humans" ]; then
        printf '_Aucune._\n'
      else
        local h
        while IFS= read -r h; do
          [ -n "$h" ] || continue
          printf -- '- [ ] `%s`\n' "$h"
        done <<< "$humans"
      fi

      printf '\n### Reprise humaine (opt-in wake)\n\n'
      printf 'Lancer [`isa-human-tick`](%s) avec **`wake_pipeline=true`** (défaut workflow = `false`) :\n\n' "$tick_url"
      # Choice workflow = nom court (antenly), jamais OWNER/NAME.
      local tick_target=${ARG_REPO##*/}
      [ -n "$tick_target" ] || tick_target=$ARG_REPO
      printf '```\n'
      printf 'target_repo: %s\n' "$tick_target"
      if [ -n "$ARG_BRANCH" ]; then
        printf 'branch: %s\n' "$ARG_BRANCH"
      fi
      printf 'isa_path: %s\n' "$ARG_ISA_REL"
      printf 'pr_number: %s\n' "$ARG_PR"
      printf 'wake_pipeline: true\n'
      printf '```\n'
      printf '\nCommentaire PR : `/human-tick %s ISC-…`\n' "$ARG_ISA_REL"

      printf '\n---\n'
      printf '_Dashboard lifeos-ci (lot P1) — 1 commentaire upsert ; liens seuls ; '
      printf "n'absorbe pas les revues completes (P5 hors perimetre)._\n"
    }
  )

  if [ -n "$ARG_OUT" ]; then
    printf '%s' "$body" > "$ARG_OUT"
  else
    printf '%s' "$body"
  fi
}

cmd_upsert() {
  ARG_ISA="" ARG_STATE="" ARG_REPO="" ARG_PR="" ARG_BRANCH="" ARG_SHA="" \
    ARG_RUN="" ARG_NEXT="" ARG_REASON="" ARG_MAXP=$DEFAULT_MAX_PARALLEL \
    ARG_LIFEOS_CI=$DEFAULT_LIFEOS_CI ARG_ISA_REL="" ARG_OUT="" ARG_DRY=0
  parse_common "$@"
  [ -n "$ARG_ISA" ] && [ -f "$ARG_ISA" ] || die "upsert : --isa requis"
  [ -n "$ARG_STATE" ] && [ -f "$ARG_STATE" ] || die "upsert : --state requis"
  [ -n "$ARG_REPO" ] || die "upsert : --repo requis"
  [ -n "$ARG_PR" ] || die "upsert : --pr requis"

  # Sauvegarde : cmd_render écrase les ARG_* (dont --out).
  local u_isa=$ARG_ISA u_state=$ARG_STATE u_repo=$ARG_REPO u_pr=$ARG_PR
  local u_branch=$ARG_BRANCH u_sha=$ARG_SHA u_run=$ARG_RUN u_next=$ARG_NEXT
  local u_reason=$ARG_REASON u_maxp=$ARG_MAXP u_lifeos=$ARG_LIFEOS_CI
  local u_isa_rel=$ARG_ISA_REL u_out=$ARG_OUT u_dry=$ARG_DRY

  local slug marker tmp
  slug=$(isa_slug_of "$u_isa")
  marker="${MARKER_PREFIX}${slug} -->"
  tmp=$(mktemp)
  local render_args=(
    --isa "$u_isa" --state "$u_state" --repo "$u_repo" --pr "$u_pr"
    --max-parallel "$u_maxp" --lifeos-ci-repo "$u_lifeos" --out "$tmp"
  )
  [ -n "$u_branch" ] && render_args+=(--branch "$u_branch")
  [ -n "$u_sha" ] && render_args+=(--head-sha "$u_sha")
  [ -n "$u_run" ] && render_args+=(--run-url "$u_run")
  [ -n "$u_next" ] && render_args+=(--next-step "$u_next")
  [ -n "$u_reason" ] && render_args+=(--reason "$u_reason")
  [ -n "$u_isa_rel" ] && render_args+=(--isa-rel "$u_isa_rel")
  cmd_render "${render_args[@]}"

  local upsert_args=(
    upsert-dashboard --repo "$u_repo" --pr "$u_pr"
    --marker "$marker" --body-file "$tmp"
  )
  if [ "$u_dry" -eq 1 ]; then
    upsert_args+=(--dry-run)
  fi
  "$HERE/pr-review-comment.sh" "${upsert_args[@]}"
  local rc=$?
  if [ -n "$u_out" ] && [ "$u_out" != "$tmp" ]; then
    cp "$tmp" "$u_out"
  fi
  rm -f "$tmp"
  return "$rc"
}

main() {
  local cmd=${1-}
  [ -n "$cmd" ] || usage
  shift || true
  case "$cmd" in
    render) cmd_render "$@" ;;
    upsert) cmd_upsert "$@" ;;
    -h|--help|help) usage ;;
    *) die "commande inconnue : $cmd" ;;
  esac
}

if [ "${BASH_SOURCE[0]}" = "$0" ]; then
  main "$@"
fi
