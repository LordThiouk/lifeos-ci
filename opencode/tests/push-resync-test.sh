#!/usr/bin/env bash
set -euo pipefail
here=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
# shellcheck source=opencode/tests/lib.sh
. "$here/tests/lib.sh"

script="$here/push-resync.sh"
guard="$here/lifeos-guard.sh"
[ -f "$script" ] || ko "script introuvable : $script"
[ -x "$guard" ] || ko "garde-fou introuvable : $guard"

tmp=$(mktemp -d "${TMPDIR:-/tmp}/push-resync.XXXXXX")
trap 'rm -rf "$tmp"' EXIT
gl=$(find_gitleaks "$tmp") || ko "gitleaks introuvable"
export GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1 GIT_TERMINAL_PROMPT=0

gt() { git -c protocol.file.allow=always "$@"; }
git_id() {
  gt -C "$1" config user.name "Sandbox"
  gt -C "$1" config user.email "sandbox@example.invalid"
}

new_sandbox() {
  local name="$1"
  local root="$tmp/$name"
  mkdir -p "$root"
  gt init -q --bare "$root/remote.git"
  gt init -q "$root/seed"
  git_id "$root/seed"
  printf 'line1\nline2\nline3\n' > "$root/seed/app.txt"
  gt -C "$root/seed" add app.txt
  gt -C "$root/seed" commit -q -m base
  gt -C "$root/seed" branch -M cursor/sandbox
  gt -C "$root/seed" remote add origin "file://$root/remote.git"
  gt -C "$root/seed" push -q origin cursor/sandbox
  gt -C "$root/remote.git" symbolic-ref HEAD refs/heads/cursor/sandbox
  gt clone -q "file://$root/remote.git" "$root/work"
  git_id "$root/work"
  gt -C "$root/work" checkout -q cursor/sandbox
  printf '%s\n' "$root"
}

run_script() {
  local root="$1" base="$2"
  bash "$script" \
    --dir "$root/work" --branch cursor/sandbox --base "$base" \
    --remote "file://$root/remote.git" --repo sandbox-toy \
    --guard "$guard" --gitleaks "$gl" --work "$root/pushwork" --write false
}

parents_count() {
  local repo="$1" rev="$2"
  local -a parts
  read -ra parts <<< "$(gt -C "$repo" rev-list --parents -n1 "$rev")"
  echo "$((${#parts[@]} - 1))"
}

echo "== cas a : linéaire, remote inchangée"
root=$(new_sandbox a)
base=$(gt -C "$root/work" rev-parse HEAD)
printf 'agent-a\n' >> "$root/work/app.txt"
gt -C "$root/work" add app.txt
gt -C "$root/work" commit -q -m "agent: a"
ha=$(gt -C "$root/work" rev-parse HEAD)
if run_script "$root" "$base" > "$root/out" 2>&1; then
  :
else
  cat "$root/out"
  ko "cas a : push en échec"
fi
tip_a=$(gt -C "$root/remote.git" rev-parse refs/heads/cursor/sandbox)
[ "$tip_a" = "$ha" ] || ko "cas a : tip $tip_a != HEAD agent $ha"
[ "$(parents_count "$root/remote.git" "$tip_a")" -eq 1 ] || ko "cas a : tip non linéaire"
sed 's/^/  /' "$root/out"
ok "cas a : push linéaire OK, tip = HEAD agent ($ha)"

echo "== cas b : merge agent, remote inchangée"
root=$(new_sandbox b)
base=$(gt -C "$root/work" rev-parse HEAD)
gt -C "$root/work" checkout -q -b feature "$base"
printf 'feature\n' > "$root/work/feature.txt"
gt -C "$root/work" add feature.txt
gt -C "$root/work" commit -q -m "agent: feature"
gt -C "$root/work" checkout -q cursor/sandbox
gt -C "$root/work" merge -q --no-ff feature -m "agent: merge feature"
hb=$(gt -C "$root/work" rev-parse HEAD)
[ "$(parents_count "$root/work" "$hb")" -eq 2 ] || ko "cas b : le commit agent n'est pas un merge"
if run_script "$root" "$base" > "$root/out" 2>&1; then
  :
else
  cat "$root/out"
  ko "cas b : push en échec"
fi
tip_b=$(gt -C "$root/remote.git" rev-parse refs/heads/cursor/sandbox)
[ "$tip_b" = "$hb" ] || ko "cas b : tip $tip_b != HEAD agent $hb"
[ "$(parents_count "$root/remote.git" "$tip_b")" -eq 2 ] || ko "cas b : merge aplati"
sed 's/^/  /' "$root/out"
ok "cas b : merge conservé (2 parents) après resync/push"

echo "== cas c : merge agent, remote avancée sur le même fichier"
root=$(new_sandbox c)
base=$(gt -C "$root/work" rev-parse HEAD)
gt -C "$root/work" checkout -q -b feature "$base"
printf 'agent-line1\nline2\nline3\n' > "$root/work/app.txt"
gt -C "$root/work" add app.txt
gt -C "$root/work" commit -q -m "agent: change line1"
gt -C "$root/work" checkout -q cursor/sandbox
gt -C "$root/work" merge -q --no-ff feature -m "agent: merge change"
hc=$(gt -C "$root/work" rev-parse HEAD)
[ "$(parents_count "$root/work" "$hc")" -eq 2 ] || ko "cas c : le commit agent n'est pas un merge"
gt clone -q "file://$root/remote.git" "$root/other"
git_id "$root/other"
gt -C "$root/other" checkout -q cursor/sandbox
printf 'remote-line1\nline2\nline3\n' > "$root/other/app.txt"
gt -C "$root/other" add app.txt
gt -C "$root/other" commit -q -m "remote: change line1"
gt -C "$root/other" push -q origin cursor/sandbox
remote_tip=$(gt -C "$root/remote.git" rev-parse refs/heads/cursor/sandbox)
set +e
run_script "$root" "$base" > "$root/out" 2>&1
rc=$?
set -e
[ "$rc" -eq 3 ] || { cat "$root/out"; ko "cas c : code $rc, attendu 3 (rescue)"; }
rescue="rescue/cursor/sandbox-${hc:0:7}"
gt -C "$root/remote.git" rev-parse --verify "refs/heads/$rescue" >/dev/null \
  || { cat "$root/out"; ko "cas c : branche $rescue absente"; }
rescue_tip=$(gt -C "$root/remote.git" rev-parse "refs/heads/$rescue")
[ "$rescue_tip" = "$hc" ] || ko "cas c : rescue $rescue_tip != HEAD agent $hc"
[ "$(parents_count "$root/remote.git" "$rescue_tip")" -eq 2 ] || ko "cas c : merge aplati dans rescue"
[ "$(gt -C "$root/remote.git" rev-parse refs/heads/cursor/sandbox)" = "$remote_tip" ] \
  || ko "cas c : la branche principale a bougé malgré l'échec"
grep -qF "$rescue" "$root/out" || ko "cas c : le message ne nomme pas $rescue"
grep -qF "${hc:0:7}" "$root/out" || ko "cas c : le message ne nomme pas le SHA ${hc:0:7}"
sed 's/^/  /' "$root/out"
ok "cas c : $rescue (${hc:0:7}) poussée avec merge intact, push principal annulé"

echo "PASS push-resync : 3/3 cas verts (a linéaire, b merge, c rescue)"
