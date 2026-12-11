#!/usr/bin/env bash
# Regroupement ordonné des branches build/* vers la branche PR (lot B).
#
#   opencode/build-merge-back.sh merge \
#     --repo-dir D --pr-branch B --order F1,F2 --run-id R --isa I \
#     [--dry-run] [--no-push]
#     → merge FF/no-ff des build/<isa>/<feature>-<run_id> dans B, dans l'ordre.
#       Conflit → code 10 + message CONFLICT ; jamais --force ; jamais main/master.
#
#   opencode/build-merge-back.sh conflict-body \
#     --feature F --build-branch BB --pr-branch B --sha S [--detail T]
#     → corps markdown commentaire PR produit (stdout)
#
#   opencode/build-merge-back.sh find-pr --repo OWNER/NAME --head BRANCH
#     → numéro PR ouverte (échoue si absente)
#
#   opencode/build-merge-back.sh post-conflict \
#     --repo OWNER/NAME --pr N --feature F --build-branch BB \
#     --pr-branch B --sha S [--detail T] [--dry-run]
#
# Interdits : push main/master, force-push, delete build/*.
# shellcheck disable=SC2015  # garde [a] && [b] || die (idiome dépôt)
set -euo pipefail

PROG=${0##*/}
HERE=$(cd "$(dirname "$0")" && pwd)
die() { printf '%s: %s\n' "$PROG" "$*" >&2; exit 2; }
usage() {
  sed -n '2,24p' "$0" | sed 's/^# \{0,1\}//' >&2
  exit 2
}

CONFLICT_RC=10

normalize_feature_token() {
  local f=${1-}
  f=${f^^}
  f=${f//[[:space:]]/}
  printf '%s' "$f" | grep -Eq '^F[0-9]+(\.[0-9]+)?(\+F[0-9]+(\.[0-9]+)?)*$' \
    || die "feature invalide : $1"
  printf '%s\n' "$f"
}

forbid_trunk() {
  case "${1-}" in
    main|master|'') die "branche interdite : ${1:-vide}" ;;
  esac
}

cmd_conflict_body() {
  local feature="" build_branch="" pr_branch="" sha="" detail=""
  while [ "$#" -gt 0 ]; do
    case "$1" in
      --feature) feature=$2; shift 2 ;;
      --build-branch) build_branch=$2; shift 2 ;;
      --pr-branch) pr_branch=$2; shift 2 ;;
      --sha) sha=$2; shift 2 ;;
      --detail) detail=$2; shift 2 ;;
      *) die "conflict-body : option inconnue : $1" ;;
    esac
  done
  [ -n "$feature" ] && [ -n "$build_branch" ] && [ -n "$pr_branch" ] && [ -n "$sha" ] \
    || die "conflict-body : arguments manquants"
  {
    printf '## Build parallèle — conflit merge-back\n\n'
    printf 'Regroupement **interrompu** (pas de force-push, pas de merge auto).\n\n'
    printf '| Champ | Valeur |\n| --- | --- |\n'
    # backticks markdown volontaire (pas d'expansion)
    # shellcheck disable=SC2016
    {
      printf '| Feature | `%s` |\n' "$feature"
      printf '| Branche build | `%s` |\n' "$build_branch"
      printf '| Branche PR | `%s` |\n' "$pr_branch"
      printf '| SHA parent (figé) | `%s` |\n' "$sha"
    }
    printf '\n### Détail\n\n'
    if [ -n "$detail" ]; then
      printf '%s\n' "$detail"
    else
      printf '_Conflit git lors du merge-back. Résoudre manuellement puis relancer la feature._\n'
    fi
    printf '\n_Commentaire uniquement sur la PR produit (pas d'\''extra_repos)._\n'
  }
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
  [ -n "$repo" ] && [ -n "$head" ] || die "find-pr : --repo et --head requis"
  forbid_trunk "$head"
  command -v gh >/dev/null 2>&1 || die "gh requis"
  local n
  n=$(gh pr list --repo "$repo" --head "$head" --state open \
    --json number --jq '.[0].number // empty' 2>/dev/null || true)
  [ -n "$n" ] || die "aucune PR ouverte pour $repo@$head — crée/ouvre la PR produit d'abord"
  printf '%s\n' "$n"
}

cmd_post_conflict() {
  local repo="" pr="" feature="" build_branch="" pr_branch="" sha="" detail="" dry=0
  while [ "$#" -gt 0 ]; do
    case "$1" in
      --repo) repo=$2; shift 2 ;;
      --pr) pr=$2; shift 2 ;;
      --feature) feature=$2; shift 2 ;;
      --build-branch) build_branch=$2; shift 2 ;;
      --pr-branch) pr_branch=$2; shift 2 ;;
      --sha) sha=$2; shift 2 ;;
      --detail) detail=$2; shift 2 ;;
      --dry-run) dry=1; shift ;;
      *) die "post-conflict : option inconnue : $1" ;;
    esac
  done
  [ -n "$repo" ] && [ -n "$pr" ] && [ -n "$feature" ] && [ -n "$build_branch" ] \
    && [ -n "$pr_branch" ] && [ -n "$sha" ] || die "post-conflict : arguments manquants"
  local body
  body=$(cmd_conflict_body --feature "$feature" --build-branch "$build_branch" \
    --pr-branch "$pr_branch" --sha "$sha" --detail "$detail")
  if [ "$dry" -eq 1 ]; then
    printf '%s\n' "$body"
    return 0
  fi
  command -v gh >/dev/null 2>&1 || die "gh requis"
  printf '%s' "$body" | gh api -X POST "repos/${repo}/issues/${pr}/comments" \
    -F body=@- --jq '{id:.id, html_url:.html_url}'
}

cmd_merge() {
  local repo_dir="" pr_branch="" order="" run_id="" isa="" dry=0 no_push=0
  while [ "$#" -gt 0 ]; do
    case "$1" in
      --repo-dir) repo_dir=$2; shift 2 ;;
      --pr-branch) pr_branch=$2; shift 2 ;;
      --order) order=$2; shift 2 ;;
      --run-id) run_id=$2; shift 2 ;;
      --isa) isa=$2; shift 2 ;;
      --dry-run) dry=1; shift ;;
      --no-push) no_push=1; shift ;;
      *) die "merge : option inconnue : $1" ;;
    esac
  done
  [ -n "$repo_dir" ] && [ -n "$pr_branch" ] && [ -n "$order" ] && [ -n "$run_id" ] && [ -n "$isa" ] \
    || die "merge : arguments manquants"
  forbid_trunk "$pr_branch"
  [ -d "$repo_dir/.git" ] || die "merge : pas un dépôt git : $repo_dir"

  local plan="$HERE/build-parallel-plan.sh"
  local feature build_branch
  local order_norm=${order//,/ }
  for feature in $order_norm; do
    [ -n "$feature" ] || continue
    feature=$(normalize_feature_token "$feature")
    build_branch=$("$plan" branch-name --isa "$isa" --feature "$feature" --run-id "$run_id")
    forbid_trunk "$build_branch"
    if [ "$dry" -eq 1 ]; then
      printf 'DRY merge %s -> %s\n' "$build_branch" "$pr_branch"
      continue
    fi
    # Checkout PR branch
    git -C "$repo_dir" checkout -q "$pr_branch" \
      || die "checkout $pr_branch impossible"
    # S'assurer que la branche build est connue localement
    if ! git -C "$repo_dir" rev-parse -q --verify "refs/heads/$build_branch" >/dev/null \
       && ! git -C "$repo_dir" rev-parse -q --verify "refs/remotes/origin/$build_branch" >/dev/null; then
      die "branche build absente : $build_branch"
    fi
    local src_ref=$build_branch
    if ! git -C "$repo_dir" rev-parse -q --verify "refs/heads/$build_branch" >/dev/null; then
      src_ref="origin/$build_branch"
    fi
    # Merge sans FF obligatoire (conserve l'historique des builds) ; jamais --force.
    if ! git -C "$repo_dir" merge --no-ff --no-edit -m \
      "fullrun(build-parallel): merge-back $feature ($build_branch)" \
      "$src_ref"; then
      git -C "$repo_dir" merge --abort 2>/dev/null || true
      printf 'CONFLICT feature=%s build_branch=%s pr_branch=%s\n' \
        "$feature" "$build_branch" "$pr_branch" >&2
      exit "$CONFLICT_RC"
    fi
    printf 'MERGED %s -> %s (%s)\n' "$build_branch" "$pr_branch" "$feature"
  done

  if [ "$dry" -eq 1 ]; then
    return 0
  fi
  local head
  head=$(git -C "$repo_dir" rev-parse HEAD)
  printf 'FINAL_SHA=%s\n' "$head"
  if [ "$no_push" -eq 1 ]; then
    return 0
  fi
  # Push FF uniquement de la branche PR (jamais main).
  forbid_trunk "$pr_branch"
  git -C "$repo_dir" push --no-verify origin "HEAD:refs/heads/$pr_branch"
}

main() {
  [ "$#" -ge 1 ] || usage
  local cmd=$1
  shift
  case "$cmd" in
    merge) cmd_merge "$@" ;;
    conflict-body) cmd_conflict_body "$@" ;;
    find-pr) cmd_find_pr "$@" ;;
    post-conflict) cmd_post_conflict "$@" ;;
    -h|--help|help) usage ;;
    *) die "commande inconnue : $cmd" ;;
  esac
}

main "$@"
