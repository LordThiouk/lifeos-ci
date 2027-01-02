#!/usr/bin/env bash
# Regroupement ordonné des branches build/* vers la branche PR (lot B).
#
#   opencode/build-merge-back.sh merge \
#     --repo-dir D --pr-branch B --order F1,F2 --run-id R --isa I \
#     [--isatool PATH] [--dry-run] [--no-push]
#     → merge FF/no-ff des build/<isa>/<feature>-<run_id> dans B, dans l'ordre.
#       Conflit ISA.md limité à l'en-tête et à Verification → union des preuves
#       puis recalcul updated/isa_stamp/progress via ISATool. Autre conflit
#       (fichier de code compris) → code 10 + message CONFLICT ;
#       jamais --force ; jamais main/master.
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
  sed -n '2,26p' "$0" | sed 's/^# \{0,1\}//' >&2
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

isa_relpath() {
  local repo_dir=$1 isa=$2
  python3 -c 'import os,sys; print(os.path.relpath(os.path.realpath(sys.argv[1]), os.path.realpath(sys.argv[2])))' \
    "$isa" "$repo_dir"
}

find_isatool() {
  if [ -n "${LIFEOS_ISATOOL:-}" ] && [ -f "$LIFEOS_ISATOOL" ]; then
    printf '%s\n' "$LIFEOS_ISATOOL"
    return 0
  fi
  if [ -n "${1:-}" ] && [ -f "$1" ]; then
    printf '%s\n' "$1"
    return 0
  fi
  if [ -n "${GITHUB_WORKSPACE:-}" ] && [ -f "$GITHUB_WORKSPACE/lifeos/LIFEOS/TOOLS/ISATool.ts" ]; then
    printf '%s\n' "$GITHUB_WORKSPACE/lifeos/LIFEOS/TOOLS/ISATool.ts"
    return 0
  fi
  return 1
}

# Recalcule progress, updated et isa_stamp via ISATool. La clé n'est ni
# affichée ni passée en argument : fichier 0600 sous un HOME temporaire.
recalc_isa_header() {
  local isa_abs=$1 isatool=$2
  command -v bun >/dev/null 2>&1 || return 1
  [ -f "$isatool" ] || return 1
  local key_home phase
  key_home=$(mktemp -d)
  mkdir -p "$key_home/.claude/LIFEOS/MEMORY/STATE"
  if [ -n "${ISA_STAMP_KEY:-}" ]; then
    ( umask 077; printf '%s' "$ISA_STAMP_KEY" > "$key_home/.claude/LIFEOS/MEMORY/STATE/.isa-stamp-key" )
  elif [ -f "${HOME}/.claude/LIFEOS/MEMORY/STATE/.isa-stamp-key" ]; then
    ( umask 077; cp "${HOME}/.claude/LIFEOS/MEMORY/STATE/.isa-stamp-key" \
      "$key_home/.claude/LIFEOS/MEMORY/STATE/.isa-stamp-key" )
  else
    rm -rf "$key_home"
    return 1
  fi
  phase=$(python3 -c 'import re,sys; t=open(sys.argv[1],encoding="utf-8").read(); m=re.search(r"^phase:\s*(\S+)", t, re.M); sys.exit(1) if not m else print(m.group(1))' "$isa_abs") \
    || { rm -rf "$key_home"; return 1; }
  if ! HOME="$key_home" bun "$isatool" set "$isa_abs" --field phase --value "$phase" >/dev/null; then
    rm -rf "$key_home"
    return 1
  fi
  if ! HOME="$key_home" bun "$isatool" verify "$isa_abs" >/dev/null; then
    rm -rf "$key_home"
    return 1
  fi
  rm -rf "$key_home"
}

# Conflit uniquement sur l'ISA : union Verification + en-tête ISATool.
# Tout autre fichier en conflit (code compris) : refus, l'appelant abort.
try_isa_union() {
  local repo_dir=$1 isa_rel=$2 isatool_arg=${3-}
  local unmerged
  unmerged=$(git -C "$repo_dir" diff --name-only --diff-filter=U)
  [ "$unmerged" = "$isa_rel" ] || return 1
  git -C "$repo_dir" rev-parse -q --verify ":1:$isa_rel" >/dev/null || return 1
  git -C "$repo_dir" rev-parse -q --verify ":2:$isa_rel" >/dev/null || return 1
  git -C "$repo_dir" rev-parse -q --verify ":3:$isa_rel" >/dev/null || return 1
  local isatool=""
  isatool=$(find_isatool "$isatool_arg") || return 1
  local work
  work=$(mktemp -d)
  git -C "$repo_dir" show ":1:$isa_rel" > "$work/base.md"
  git -C "$repo_dir" show ":2:$isa_rel" > "$work/ours.md"
  git -C "$repo_dir" show ":3:$isa_rel" > "$work/theirs.md"
  if ! python3 "$HERE/isa-merge-union.py" \
      --base "$work/base.md" --ours "$work/ours.md" --theirs "$work/theirs.md" \
      --out "$work/union.md"; then
    rm -rf "$work"
    return 1
  fi
  cp "$work/union.md" "$repo_dir/$isa_rel" || { rm -rf "$work"; return 1; }
  if ! recalc_isa_header "$repo_dir/$isa_rel" "$isatool"; then
    rm -rf "$work"
    return 1
  fi
  rm -rf "$work"
  git -C "$repo_dir" add -- "$isa_rel" || return 1
  if [ -n "$(git -C "$repo_dir" diff --name-only --diff-filter=U)" ]; then
    return 1
  fi
  git -C "$repo_dir" commit --no-edit --no-verify -q || return 1
}

cmd_merge() {
  local repo_dir="" pr_branch="" order="" run_id="" isa="" dry=0 no_push=0 isatool=""
  while [ "$#" -gt 0 ]; do
    case "$1" in
      --repo-dir) repo_dir=$2; shift 2 ;;
      --pr-branch) pr_branch=$2; shift 2 ;;
      --order) order=$2; shift 2 ;;
      --run-id) run_id=$2; shift 2 ;;
      --isa) isa=$2; shift 2 ;;
      --isatool) isatool=$2; shift 2 ;;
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
  local feature build_branch isa_rel=""
  local order_norm=${order//,/ }
  if [ "$dry" -eq 0 ]; then
    isa_rel=$(isa_relpath "$repo_dir" "$isa")
  fi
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
      if try_isa_union "$repo_dir" "$isa_rel" "$isatool"; then
        printf 'UNION isa=%s feature=%s\n' "$isa_rel" "$feature"
      else
        git -C "$repo_dir" merge --abort 2>/dev/null || true
        printf 'CONFLICT feature=%s build_branch=%s pr_branch=%s\n' \
          "$feature" "$build_branch" "$pr_branch" >&2
        exit "$CONFLICT_RC"
      fi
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
