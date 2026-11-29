#!/usr/bin/env bash
set -euo pipefail

usage() {
  cat >&2 <<'USAGE'
usage: push-resync.sh --dir DIR --branch BRANCH --base SHA --remote URL \
                      --repo OWNER/NAME --guard PATH --gitleaks PATH \
                      --work DIR [--write true|false]
USAGE
}

die() { printf '::error::%s\n' "$*" >&2; exit 1; }
gclean() { git -c core.hooksPath=/dev/null -c core.fsmonitor=false "$@"; }

dir=""; branch=""; base=""; remote=""; repo=""; guard=""; gitleaks=""; work=""; write="false"

while [ "$#" -gt 0 ]; do
  case "$1" in
    --dir) dir="${2-}"; shift 2 ;;
    --branch) branch="${2-}"; shift 2 ;;
    --base) base="${2-}"; shift 2 ;;
    --remote) remote="${2-}"; shift 2 ;;
    --repo) repo="${2-}"; shift 2 ;;
    --guard) guard="${2-}"; shift 2 ;;
    --gitleaks) gitleaks="${2-}"; shift 2 ;;
    --work) work="${2-}"; shift 2 ;;
    --write) write="${2-}"; shift 2 ;;
    -h|--help) usage; exit 0 ;;
    *) usage; die "option inconnue : $1" ;;
  esac
done

[ -n "$dir" ] || { usage; die "dir vide"; }
[ -n "$branch" ] || { usage; die "branch vide"; }
[ -n "$base" ] || { usage; die "base vide"; }
[ -n "$remote" ] || { usage; die "remote vide"; }
[ -n "$repo" ] || { usage; die "repo vide"; }
[ -n "$guard" ] || { usage; die "guard vide"; }
[ -n "$gitleaks" ] || { usage; die "gitleaks vide"; }
[ -n "$work" ] || { usage; die "work vide"; }

[ -d "$dir/.git" ] || die "$repo : dépôt absent"
[ "$(gclean -C "$dir" rev-parse --abbrev-ref HEAD)" = "$branch" ] \
  || die "$repo : branche $branch modifiée par l'agent"
[ -x "$guard" ] || die "$repo : garde-fou absent : $guard"
[ -x "$gitleaks" ] || die "$repo : gitleaks absent : $gitleaks"
mkdir -p "$work"

sanitize() { printf '%s' "$1" | tr -c 'A-Za-z0-9._-' '_'; }

publish() {
  local h="$1" dest="$2" label="$3"
  local b
  b="$work/$(sanitize "$label").git"
  rm -rf "$b"
  git init -q --bare "$b"
  env -i PATH=/usr/local/bin:/usr/bin:/bin HOME="${HOME:-/tmp}" \
    GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1 GIT_TERMINAL_PROMPT=0 \
    GIT_CONFIG_COUNT=1 \
    GIT_CONFIG_KEY_0=protocol.file.allow GIT_CONFIG_VALUE_0=always \
    git -C "$b" fetch -q --no-tags \
    "file://$(cd "$dir" && pwd)" "+refs/heads/$branch:refs/heads/$dest" >/dev/null
  [ "$(git -C "$b" rev-parse "refs/heads/$dest")" = "$h" ] \
    || die "$repo : copie locale incohérente"
  git -C "$b" symbolic-ref HEAD "refs/heads/$dest"
  env -i PATH=/usr/local/bin:/usr/bin:/bin HOME="${HOME:-/tmp}" \
    GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1 GIT_TERMINAL_PROMPT=0 \
    GIT_CONFIG_COUNT=2 \
    GIT_CONFIG_KEY_0=core.hooksPath GIT_CONFIG_VALUE_0=/dev/null \
    GIT_CONFIG_KEY_1=http.https://github.com/.extraheader \
    GIT_CONFIG_VALUE_1="${PUSH_HTTP_AUTH:-}" \
    git -C "$b" push --no-verify --porcelain "$remote" \
    "HEAD:refs/heads/$dest" >/dev/null
}

rescue_push() {
  local h="$1"
  local sha7="${h:0:7}"
  local rescue="rescue/$branch-$sha7"
  gclean -C "$dir" merge-base --is-ancestor "$base" "$h" \
    || die "$repo : historique réécrit depuis le SHA de départ"
  bash "$guard" destination "$write" "LordThiouk/$repo" "$rescue" \
    || die "$repo : destination rescue refusée ($rescue)"
  "$gitleaks" detect --source "$dir" \
    --log-opts="$base..$h" --no-banner --redact >/dev/null \
    || die "$repo : gitleaks a détecté un secret dans $base..$h"
  publish "$h" "$rescue" "$rescue"
  printf '::error::%s : %s (%s) poussée ; rebase en conflit, push principal annulé\n' \
    "$repo" "$rescue" "$sha7" >&2
  exit 3
}

normal_push() {
  local h="$1"
  gclean -C "$dir" merge-base --is-ancestor "$base" "$h" \
    || die "$repo : historique réécrit depuis le SHA de départ"
  bash "$guard" destination "$write" "LordThiouk/$repo" "$branch" \
    || die "$repo : destination refusée ($branch)"
  "$gitleaks" detect --source "$dir" \
    --log-opts="$base..$h" --no-banner --redact >/dev/null \
    || die "$repo : gitleaks a détecté un secret dans $base..$h"
  publish "$h" "$branch" "$branch"
  echo "Push OK : $repo@$branch (${h:0:7})"
}

h0=$(gclean -C "$dir" rev-parse HEAD)

if env -i PATH=/usr/local/bin:/usr/bin:/bin HOME="${HOME:-/tmp}" \
     GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1 GIT_TERMINAL_PROMPT=0 \
     GIT_CONFIG_COUNT=1 \
     GIT_CONFIG_KEY_0=http.https://github.com/.extraheader \
     GIT_CONFIG_VALUE_0="${PUSH_HTTP_AUTH:-}" \
     git -C "$dir" ls-remote --exit-code --heads "$remote" "refs/heads/$branch" \
     >/dev/null 2>&1; then
  env -i PATH=/usr/local/bin:/usr/bin:/bin HOME="${HOME:-/tmp}" \
    GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1 GIT_TERMINAL_PROMPT=0 \
    GIT_CONFIG_COUNT=1 \
    GIT_CONFIG_KEY_0=http.https://github.com/.extraheader \
    GIT_CONFIG_VALUE_0="${PUSH_HTTP_AUTH:-}" \
    git -C "$dir" fetch --no-tags "$remote" \
    "+refs/heads/$branch:refs/remotes/origin/$branch" >/dev/null \
    || die "$repo : fetch $remote $branch impossible"
  upstream="refs/remotes/origin/$branch"
  if [ -n "$(gclean -C "$dir" rev-list --merges "$upstream..HEAD")" ]; then
    rebase_args=(--rebase-merges "$upstream")
  else
    rebase_args=("$upstream")
  fi
  if ! gclean -C "$dir" rebase "${rebase_args[@]}" >/dev/null 2>&1; then
    gclean -C "$dir" rebase --abort >/dev/null 2>&1 || true
    [ "$(gclean -C "$dir" rev-parse HEAD)" = "$h0" ] \
      || die "$repo : rebase --abort n'a pas restauré HEAD ($h0)"
    rescue_push "$h0"
  fi
fi

h=$(gclean -C "$dir" rev-parse HEAD)
normal_push "$h"
