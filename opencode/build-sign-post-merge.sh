#!/usr/bin/env bash
# Signature carry **après** merge-back réussi (lot B).
#
#   opencode/build-sign-post-merge.sh sign \
#     --repo-dir D --isa-rel PATH [--dry-run] [--step 4]
#     → signe le carry sur le SHA HEAD actuel de la branche PR (jamais sur build/*).
#       Étape 4 (build) : pas de --feature (API LifeOS actuelle) ; SHA final PR.
#
#   opencode/build-sign-post-merge.sh isc-plan \
#     --isa I [--features F1,F2] [--json]
#     → plan ISC-par-ISC (cible règle 2/12) : feature → liste ISC.
#       Transition : documente --feature/--agents (step 5 verify) jusqu'au lot LifeOS
#       qui étendra la signature build ISC-stricte.
#
#   opencode/build-sign-post-merge.sh assert-final-sha \
#     --repo-dir D --expected S
#     → échoue si HEAD != S (garde anti signature mid-flight)
#
# Interdits : signer sans merge-back ; force ; main/master.
# shellcheck disable=SC2015  # garde [a] && [b] || die (idiome dépôt)
set -euo pipefail

PROG=${0##*/}
HERE=$(cd "$(dirname "$0")" && pwd)
die() { printf '%s: %s\n' "$PROG" "$*" >&2; exit 2; }
usage() {
  sed -n '2,22p' "$0" | sed 's/^# \{0,1\}//' >&2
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

cmd_assert_final_sha() {
  local repo_dir="" expected=""
  while [ "$#" -gt 0 ]; do
    case "$1" in
      --repo-dir) repo_dir=$2; shift 2 ;;
      --expected) expected=$2; shift 2 ;;
      *) die "assert-final-sha : option inconnue : $1" ;;
    esac
  done
  [ -n "$repo_dir" ] && [ -n "$expected" ] || die "assert-final-sha : arguments manquants"
  local head
  head=$(git -C "$repo_dir" rev-parse HEAD)
  [ "$head" = "$expected" ] || die "SHA final divergé : head=$head expected=$expected"
  printf '%s\n' "$head"
}

cmd_isc_plan() {
  local isa="" features_arg="" json=0
  while [ "$#" -gt 0 ]; do
    case "$1" in
      --isa) isa=$2; shift 2 ;;
      --features) features_arg=$2; shift 2 ;;
      --json) json=1; shift ;;
      *) die "isc-plan : option inconnue : $1" ;;
    esac
  done
  [ -n "$isa" ] && [ -f "$isa" ] || die "isc-plan : --isa requis"
  command -v jq >/dev/null 2>&1 || die "jq requis"

  # Une entrée par feature (extract), pas la fusion <3 ISC de `list`.
  local -a feats=()
  local f raw iscs
  if [ -n "$features_arg" ]; then
    raw=${features_arg//,/ }
    for f in $raw; do
      [ -n "$f" ] || continue
      f=${f^^}
      feats+=("$f")
    done
  else
    while IFS= read -r f; do
      [ -n "$f" ] || continue
      feats+=("$f")
    done < <("$HERE/isa-features.sh" list "$isa" --json | jq -r '.features[].id')
  fi
  [ "${#feats[@]}" -gt 0 ] || die "isc-plan : aucune feature"

  if [ "$json" -eq 1 ]; then
    printf '{"target":"isc-per-isc","transition":"FullRunSignBuild --feature/--agents (step 5 verify) jusqu au lot LifeOS ISC-strict","build_sign_step":4,"build_sign_note":"step 4 signe le SHA final PR apres merge-back ; pas de sign sur build/*","features":['
    local first=1
    for f in "${feats[@]}"; do
      iscs=$("$HERE/isa-features.sh" extract "$isa" --feature "$f" 2>/dev/null \
        | grep -oE 'ISC-[A-Za-z0-9._-]+' | jq -R . | jq -s -c 'unique' || printf '[]')
      [ "$first" -eq 1 ] || printf ','
      first=0
      printf '{"id":"%s","iscs":%s}' "$(json_escape "$f")" "$iscs"
    done
    printf ']}\n'
    return 0
  fi
  for f in "${feats[@]}"; do
    iscs=$("$HERE/isa-features.sh" extract "$isa" --feature "$f" 2>/dev/null \
      | grep -oE 'ISC-[A-Za-z0-9._-]+' | paste -sd, - || true)
    printf '%s\t%s\n' "$f" "$iscs"
  done
}

cmd_sign() {
  local repo_dir="" isa_rel="" dry=0 step=4
  while [ "$#" -gt 0 ]; do
    case "$1" in
      --repo-dir) repo_dir=$2; shift 2 ;;
      --isa-rel) isa_rel=$2; shift 2 ;;
      --step) step=$2; shift 2 ;;
      --dry-run) dry=1; shift ;;
      *) die "sign : option inconnue : $1" ;;
    esac
  done
  [ -n "$repo_dir" ] && [ -n "$isa_rel" ] || die "sign : --repo-dir et --isa-rel requis"
  [ -d "$repo_dir/.git" ] || die "sign : pas un dépôt : $repo_dir"
  [ -f "$repo_dir/$isa_rel" ] || die "sign : ISA absente : $isa_rel"
  local branch
  branch=$(git -C "$repo_dir" rev-parse --abbrev-ref HEAD)
  case "$branch" in
    main|master) die "sign : refus sur $branch" ;;
    build/*) die "sign : refus sur branche build/* ($branch) — signature seulement après merge-back" ;;
  esac
  local sha
  sha=$(git -C "$repo_dir" rev-parse HEAD)
  if [ "$dry" -eq 1 ]; then
    printf 'DRY sign step=%s sha=%s isa=%s branch=%s\n' "$step" "$sha" "$isa_rel" "$branch"
    printf 'TRANSITION note: cible ISC-par-ISC (lot LifeOS) ; step 4 actuel = SHA final PR\n'
    return 0
  fi
  local sb="${LIFEOS_SIGN_BUILD:-$GITHUB_WORKSPACE/lifeos/LIFEOS/TOOLS/FullRunSignBuild.ts}"
  if [ ! -f "$sb" ]; then
    # Cherche relatif au workspace tools
    if [ -f "$HERE/../../lifeos/LIFEOS/TOOLS/FullRunSignBuild.ts" ]; then
      sb="$HERE/../../lifeos/LIFEOS/TOOLS/FullRunSignBuild.ts"
    fi
  fi
  [ -f "$sb" ] || die "FullRunSignBuild.ts introuvable (lifeos_ref trop ancien ?)"
  command -v bun >/dev/null 2>&1 || die "bun requis"
  [ -n "${ISA_STAMP_KEY:-}" ] || die "ISA_STAMP_KEY absente"
  local key_home
  key_home=$(mktemp -d)
  mkdir -p "$key_home/.claude/LIFEOS/MEMORY/STATE"
  ( umask 077; printf '%s' "$ISA_STAMP_KEY" > "$key_home/.claude/LIFEOS/MEMORY/STATE/.isa-stamp-key" )
  # Step 4 : pas de --feature (API actuelle). SHA = HEAD PR après merge-back.
  if ! HOME="$key_home" bun "$sb" --isa "$repo_dir/$isa_rel" --step "$step"; then
    rm -rf "$key_home"
    die "signature carry step $step échouée"
  fi
  rm -rf "$key_home"
  local carry_rel
  carry_rel="$(dirname "$isa_rel")/fullrun-carry.json"
  if [ -n "$(git -C "$repo_dir" status --porcelain -- "$carry_rel" 2>/dev/null)" ]; then
    git -C "$repo_dir" add -- "$carry_rel"
    git -C "$repo_dir" -c user.name="Papa Diop" \
      -c user.email="76528706+LordThiouk@users.noreply.github.com" \
      commit --no-verify -q -m "fullrun(build-parallel): signature carry post-merge-back [skip ci]"
  fi
  sha=$(git -C "$repo_dir" rev-parse HEAD)
  printf 'SIGNED_SHA=%s\n' "$sha"
}

main() {
  [ "$#" -ge 1 ] || usage
  local cmd=$1
  shift
  case "$cmd" in
    sign) cmd_sign "$@" ;;
    isc-plan) cmd_isc_plan "$@" ;;
    assert-final-sha) cmd_assert_final_sha "$@" ;;
    -h|--help|help) usage ;;
    *) die "commande inconnue : $cmd" ;;
  esac
}

main "$@"
