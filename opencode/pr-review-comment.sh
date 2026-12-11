#!/usr/bin/env bash
# Commentaires de revue verify/Max sur la PR **produit** uniquement (lots C/D).
#
#   opencode/pr-review-comment.sh post-cell \
#     --repo OWNER/NAME --pr N --feature F --role R --sha S \
#     --model M --verdict PASS|BLOCK [--blocking T] [--body-file F] \
#     [--kind verify|max] [--dry-run]
#
#   opencode/pr-review-comment.sh post-recap \
#     --repo OWNER/NAME --pr N --sha S --table-file F \
#     [--kind verify|max] [--dry-run]
#
#   opencode/pr-review-comment.sh find-pr --repo OWNER/NAME --head BRANCH
#
#   opencode/pr-review-comment.sh truncate --text-file F [--limit N]
#
#   opencode/pr-review-comment.sh upsert-dashboard \
#     --repo OWNER/NAME --pr N --marker "<!-- … -->" --body-file F [--dry-run]
#     → trouve le commentaire portant le marqueur → PATCH ; sinon POST.
#       Un seul commentaire dashboard vivant (lot P1). Pas d'extra_repos.
#
# Aucun secret affiché. Écrit uniquement via `gh` (GH_TOKEN / CI_TOKEN).
# Refuse extra_repos : l'appelant doit passer le dépôt produit seul.
# Surcharge tests : PR_REVIEW_GH=/chemin/mock-gh
set -euo pipefail

PROG=${0##*/}
die() { printf '%s: %s\n' "$PROG" "$*" >&2; exit 2; }
usage() {
  sed -n '2,22p' "$0" | sed 's/^# \{0,1\}//' >&2
  exit 2
}

# Limite GitHub ~65536 ; marge pour en-tête + footer.
DEFAULT_LIMIT=60000

gh_bin() {
  if [ -n "${PR_REVIEW_GH:-}" ]; then
    printf '%s' "$PR_REVIEW_GH"
  else
    printf 'gh'
  fi
}

require_gh() {
  local g
  g=$(gh_bin)
  if [ "$g" = gh ]; then
    command -v gh >/dev/null 2>&1 || die "gh requis"
  else
    [ -x "$g" ] || die "PR_REVIEW_GH non exécutable : $g"
  fi
}

post_issue_comment() {
  local repo=$1 pr=$2 body=$3
  require_gh
  # Corps via stdin pour éviter les fuites argv / longueur.
  printf '%s' "$body" | "$(gh_bin)" api -X POST "repos/${repo}/issues/${pr}/comments" \
    -F body=@- --jq '{id:.id, html_url:.html_url, action:"created"}'
}

patch_issue_comment() {
  local repo=$1 comment_id=$2 body=$3
  require_gh
  printf '%s' "$body" | "$(gh_bin)" api -X PATCH "repos/${repo}/issues/comments/${comment_id}" \
    -F body=@- --jq '{id:.id, html_url:.html_url, action:"updated"}'
}

cmd_find_pr() {
  local repo="" head=""
  while [ "$#" -gt 0 ]; do
    case "$1" in
      --repo) repo=$2; shift 2 ;;
      --head) head=$2; shift 2 ;;
      *) die "find-pr : option inconnue : $1" ;;
    esac
  done
  if [ -z "$repo" ] || [ -z "$head" ]; then
    die "find-pr : --repo et --head requis"
  fi
  case "$head" in main|master) die "find-pr : branche interdite ($head)" ;; esac
  require_gh
  local n
  n=$("$(gh_bin)" pr list --repo "$repo" --head "$head" --state open \
    --json number --jq '.[0].number // empty' 2>/dev/null || true)
  [ -n "$n" ] || die "aucune PR ouverte pour $repo@$head — crée/ouvre la PR produit d'abord"
  printf '%s\n' "$n"
}

# Trouve l'id du premier commentaire d'issue contenant le marqueur exact.
find_comment_id_by_marker() {
  local repo=$1 pr=$2 marker=$3
  require_gh
  command -v jq >/dev/null 2>&1 || die "jq requis pour upsert-dashboard"
  local g page=1 raw id count
  g=$(gh_bin)
  while [ "$page" -le 20 ]; do
    raw=$("$g" api "repos/${repo}/issues/${pr}/comments?per_page=100&page=${page}" 2>/dev/null || printf '[]')
    id=$(printf '%s' "$raw" | jq -r --arg m "$marker" \
      '[.[] | select(.body | type == "string" and contains($m)) | .id][0] // empty')
    if [ -n "$id" ]; then
      printf '%s\n' "$id"
      return 0
    fi
    count=$(printf '%s' "$raw" | jq 'length')
    [ "$count" = 100 ] || break
    page=$((page + 1))
  done
  return 1
}

cmd_upsert_dashboard() {
  local repo="" pr="" marker="" body_file="" dry=0
  while [ "$#" -gt 0 ]; do
    case "$1" in
      --repo) repo=$2; shift 2 ;;
      --pr) pr=$2; shift 2 ;;
      --marker) marker=$2; shift 2 ;;
      --body-file) body_file=$2; shift 2 ;;
      --dry-run) dry=1; shift ;;
      *) die "upsert-dashboard : option inconnue : $1" ;;
    esac
  done
  if [ -z "$repo" ] || [ -z "$pr" ] || [ -z "$marker" ] || [ -z "$body_file" ]; then
    die "upsert-dashboard : --repo --pr --marker --body-file requis"
  fi
  [ -f "$body_file" ] || die "upsert-dashboard : body-file introuvable"
  case "$repo" in
    *,*) die "upsert-dashboard : extra_repos interdit (un seul dépôt produit)" ;;
  esac
  # Garantit la présence du marqueur (idempotence / find).
  if ! grep -Fq -- "$marker" "$body_file"; then
    die "upsert-dashboard : marqueur absent du body-file"
  fi
  local body
  body=$(cmd_truncate --text-file "$body_file")
  local existing=""
  existing=$(find_comment_id_by_marker "$repo" "$pr" "$marker" || true)
  if [ "$dry" -eq 1 ]; then
    if [ -n "$existing" ]; then
      printf 'action=updated\nid=%s\ndry_run=true\n' "$existing"
    else
      printf 'action=created\nid=\ndry_run=true\n'
    fi
    printf '%s\n' "$body"
    return 0
  fi
  if [ -n "$existing" ]; then
    patch_issue_comment "$repo" "$existing" "$body"
  else
    post_issue_comment "$repo" "$pr" "$body"
  fi
}

cmd_truncate() {
  local file="" limit=$DEFAULT_LIMIT
  while [ "$#" -gt 0 ]; do
    case "$1" in
      --text-file) file=$2; shift 2 ;;
      --limit) limit=$2; shift 2 ;;
      *) die "truncate : option inconnue : $1" ;;
    esac
  done
  if [ -z "$file" ] || [ ! -f "$file" ]; then
    die "truncate : --text-file requis"
  fi
  local size
  size=$(wc -c < "$file" | tr -d ' ')
  if [ "$size" -le "$limit" ]; then
    cat "$file"
    return 0
  fi
  head -c "$limit" "$file"
  printf '\n\n…[tronqué %s → %s octets ; voir artifact du run]\n' "$size" "$limit"
}

build_cell_body() {
  local feature=$1 role=$2 sha=$3 model=$4 verdict=$5 blocking=$6 extra=$7 kind=$8
  local title lot
  case "$kind" in
    max)
      title="Max parallèle — ${feature}"
      lot="lot D"
      ;;
    *)
      title="Verify parallèle — ${feature} × ${role}"
      lot="lot C"
      ;;
  esac
  {
    printf '## %s\n\n' "$title"
    printf '| Champ | Valeur |\n| --- | --- |\n'
    printf '| Fonctionnalité | %s |\n' "\`$feature\`"
    printf '| Rôle | %s |\n' "\`$role\`"
    printf '| SHA | %s |\n' "\`$sha\`"
    printf '| Model | %s |\n' "\`${model:-—(non fourni)}\`"
    printf '| Verdict | **%s** |\n' "$verdict"
    printf '\n### Points bloquants\n\n'
    if [ -n "$blocking" ]; then
      printf '%s\n' "$blocking"
    else
      if [ "$verdict" = PASS ]; then
        printf '_Aucun._\n'
      else
        printf '_Non détaillés (voir logs du job)._\n'
      fi
    fi
    if [ -n "$extra" ]; then
      printf '\n### Détail\n\n%s\n' "$extra"
    fi
    printf '\n---\n_Commentaire automatisé lifeos-ci (%s) — dépôt produit uniquement._\n' "$lot"
  }
}

cmd_post_cell() {
  local repo="" pr="" feature="" role="" sha="" model="" verdict="" blocking="" body_file="" kind=verify dry=0
  while [ "$#" -gt 0 ]; do
    case "$1" in
      --repo) repo=$2; shift 2 ;;
      --pr) pr=$2; shift 2 ;;
      --feature) feature=$2; shift 2 ;;
      --role) role=$2; shift 2 ;;
      --sha) sha=$2; shift 2 ;;
      --model) model=$2; shift 2 ;;
      --verdict) verdict=$2; shift 2 ;;
      --blocking) blocking=$2; shift 2 ;;
      --body-file) body_file=$2; shift 2 ;;
      --kind) kind=$2; shift 2 ;;
      --dry-run) dry=1; shift ;;
      *) die "post-cell : option inconnue : $1" ;;
    esac
  done
  if [ -z "$repo" ] || [ -z "$pr" ] || [ -z "$feature" ] || [ -z "$role" ] \
    || [ -z "$sha" ] || [ -z "$verdict" ]; then
    die "post-cell : arguments manquants"
  fi
  case "${kind,,}" in
    max) kind=max ;;
    verify|"") kind=verify ;;
    *) die "post-cell : --kind invalide (verify|max)" ;;
  esac
  case "${verdict^^}" in
    PASS) verdict=PASS ;;
    BLOCK|FAIL) verdict=BLOCK ;;
    *) die "post-cell : verdict invalide : $verdict" ;;
  esac
  local extra=""
  if [ -n "$body_file" ]; then
    [ -f "$body_file" ] || die "post-cell : body-file introuvable"
    extra=$(cat "$body_file")
  fi
  local body
  body=$(build_cell_body "$feature" "$role" "$sha" "$model" "$verdict" "$blocking" "$extra" "$kind")
  local tmp
  tmp=$(mktemp)
  printf '%s' "$body" > "$tmp"
  body=$(cmd_truncate --text-file "$tmp")
  rm -f "$tmp"
  if [ "$dry" -eq 1 ]; then
    printf '%s\n' "$body"
    return 0
  fi
  post_issue_comment "$repo" "$pr" "$body"
}

cmd_post_recap() {
  local repo="" pr="" sha="" table_file="" kind=verify dry=0
  while [ "$#" -gt 0 ]; do
    case "$1" in
      --repo) repo=$2; shift 2 ;;
      --pr) pr=$2; shift 2 ;;
      --sha) sha=$2; shift 2 ;;
      --table-file) table_file=$2; shift 2 ;;
      --kind) kind=$2; shift 2 ;;
      --dry-run) dry=1; shift ;;
      *) die "post-recap : option inconnue : $1" ;;
    esac
  done
  if [ -z "$repo" ] || [ -z "$pr" ] || [ -z "$sha" ] || [ -z "$table_file" ]; then
    die "post-recap : arguments manquants"
  fi
  [ -f "$table_file" ] || die "post-recap : table-file introuvable"
  case "${kind,,}" in
    max) kind=max ;;
    verify|"") kind=verify ;;
    *) die "post-recap : --kind invalide (verify|max)" ;;
  esac
  local body
  body=$(
    {
      if [ "$kind" = max ]; then
        printf '## Max parallèle — récapitulatif\n\n'
        printf 'SHA figé : %s\n\n' "\`$sha\`"
        printf 'Max **global** (cohérence) ne tourne que si **tous** les Max feature sont PASS.\n\n'
      else
        printf '## Verify parallèle — récapitulatif\n\n'
        printf 'SHA figé : %s\n\n' "\`$sha\`"
        printf 'Une fonctionnalité est **PASS** seulement si ses **3** rôles (code-reviewer, Silas, Forge) sont PASS au hash ISC courant.\n\n'
      fi
      cat "$table_file"
      if [ "$kind" = max ]; then
        printf '\n\n---\n_Commentaire automatisé lifeos-ci (lot D) — dépôt produit uniquement._\n'
      else
        printf '\n\n---\n_Commentaire automatisé lifeos-ci (lot C) — dépôt produit uniquement._\n'
      fi
    }
  )
  local tmp
  tmp=$(mktemp)
  printf '%s' "$body" > "$tmp"
  body=$(cmd_truncate --text-file "$tmp")
  rm -f "$tmp"
  if [ "$dry" -eq 1 ]; then
    printf '%s\n' "$body"
    return 0
  fi
  post_issue_comment "$repo" "$pr" "$body"
}

cmd=${1-}
[ -n "$cmd" ] || usage
shift || true
case "$cmd" in
  post-cell) cmd_post_cell "$@" ;;
  post-recap) cmd_post_recap "$@" ;;
  find-pr) cmd_find_pr "$@" ;;
  truncate) cmd_truncate "$@" ;;
  upsert-dashboard) cmd_upsert_dashboard "$@" ;;
  -h|--help) usage ;;
  *) die "commande inconnue : $cmd" ;;
esac
