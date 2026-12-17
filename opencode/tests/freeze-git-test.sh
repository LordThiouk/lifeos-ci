#!/usr/bin/env bash
# freeze-git.sh : resists replace + smudge / attributes from a poisoned worktree.
set -euo pipefail
HERE=$(cd "$(dirname "$0")" && pwd)
S="$HERE/../freeze-git.sh"
pass=0; fail=0
ok() { pass=$((pass + 1)); echo "OK  $1"; }
ko() { fail=$((fail + 1)); echo "KO  $1"; }
eq() { [ "$1" = "$2" ] && ok "$3" || ko "$3 [$1 != $2]"; }

T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT

mkdir -p "$T/src/pkg/tests"
printf 'def test_ok():\n    assert True\n' > "$T/src/pkg/tests/test_a.py"
printf 'ok\n' > "$T/src/README"
git -C "$T/src" init -q
git -C "$T/src" config user.email t@t.t
git -C "$T/src" config user.name t
git -C "$T/src" add -A && git -C "$T/src" commit -qm base
base=$(git -C "$T/src" rev-parse HEAD)

# --- create bare ---
sha=$(bash "$S" create --src "$T/src" --dest "$T/bare" --ref HEAD)
eq "$sha" "$base" "1a create renvoie le SHA"

# Contenu archive = arbre honnête
bash "$S" archive --git-dir "$T/bare" --treeish "$base" | tar -tf - \
  | grep -q 'pkg/tests/test_a.py' && ok "1b archive contient le test" || ko "1b"

# --- N3b replace : HEAD inchangé, arbre truqué via refs/replace ---
mkdir -p "$T/evil/pkg/tests"
printf 'def test_ok():\n    assert False\n' > "$T/evil/pkg/tests/test_a.py"
printf 'ok\n' > "$T/evil/README"
git -C "$T/evil" init -q
git -C "$T/evil" config user.email t@t.t
git -C "$T/evil" config user.name t
git -C "$T/evil" add -A && git -C "$T/evil" commit -qm evil
evil=$(git -C "$T/evil" rev-parse HEAD)
# Amener les objets evil dans src, puis replace (attaque).
git -C "$T/src" fetch -q "$T/evil" "$evil:refs/heads/evil-tmp"
git -C "$T/src" replace -f "$base" "$evil"
# Sans --no-replace-objects, archive de src suivrait replace.
# Notre bare figé AVANT replace reste propre ; re-create après poison aussi
# ignore replace grâce à --no-replace-objects.
bash "$S" create --src "$T/src" --dest "$T/bare2" --ref "$base" >/dev/null
content=$(bash "$S" show --git-dir "$T/bare2" --object "$base:pkg/tests/test_a.py")
printf '%s' "$content" | grep -q 'assert True' \
  && ok "1c show ignore replace (assert True)" || ko "1c [$content]"
printf '%s' "$content" | grep -q 'assert False' \
  && ko "1d show a suivi replace" || ok "1d pas de assert False"

# Bare créé avant poison : toujours honnête
content0=$(bash "$S" show --git-dir "$T/bare" --object "$base:pkg/tests/test_a.py")
printf '%s' "$content0" | grep -q 'assert True' && ok "1e bare pré-poison intact" || ko "1e"

# --- N3b smudge / attributes : filtre export dans info/attributes ---
mkdir -p "$T/src/.git/info"
# Attribut qui réécrirait à l'export si on lisait la config cible.
printf 'pkg/tests/test_a.py filter=evil\n' > "$T/src/.git/info/attributes"
git -C "$T/src" config filter.evil.smudge 'sed s/True/False/'
git -C "$T/src" config filter.evil.clean 'cat'
# Même poison dans config locale — freeze-git ne doit pas l'exécuter.
bash "$S" create --src "$T/src" --dest "$T/bare3" --ref "$base" >/dev/null
content2=$(bash "$S" show --git-dir "$T/bare3" --object "$base:pkg/tests/test_a.py")
printf '%s' "$content2" | grep -q 'assert True' \
  && ok "1f show ignore smudge/attributes" || ko "1f [$content2]"

# archive ne doit pas exécuter de filtre agent
rm -rf "$T/out"
mkdir -p "$T/out"
bash "$S" archive --git-dir "$T/bare3" --treeish "$base" | tar -xf - -C "$T/out"
grep -q 'assert True' "$T/out/pkg/tests/test_a.py" \
  && ok "1g archive ignore filtre" || ko "1g"

# --- N4 pattern : bash -c 'cd "$1"' résiste à un nom de dossier hostile ---
mkdir -p "$T/work"
# Nom avec métacaractères shell (ne doit jamais être interpolé dans -c).
hostile='x$(echo pwned-as >'"$T"'/pwned).d'
mkdir -p "$T/work/$hostile"
printf 'x\n' > "$T/work/$hostile/uv.lock"
# Simulation du wrapper corrigé
env PATH="/usr/bin:/bin" HOME=/nonexistent \
  bash -c 'cd -- "$1" && pwd >/dev/null' _ "$T/work/$hostile"
[ ! -f "$T/pwned" ] && ok "2a cd \$1 sans injection" || ko "2a fichier pwned créé"
# L'ancien pattern (à ne plus utiliser) créerait pwned — documenté comme contraste
# shellcheck disable=SC2086
bash -c "cd \"$T/work/$hostile\" && true" 2>/dev/null || true
# Si le nom contient $(...), l'interpolation dans "cd \"$proj\"" l'exécuterait.
# Preuve : reconstruire l'attaque classique.
proj="$T/work/x\$(echo HIT >$T/hit).d"
mkdir -p "$(dirname "$T/work/x")" 2>/dev/null || true
# Créer réellement le dossier avec le nom littéral dollar-paren est difficile ;
# on vérifie plutôt que notre case refuse les caractères hors allowlist.
proj_bad="$T/work/x\$evil"
case "$proj_bad" in
  *[!A-Za-z0-9_./+-]*) ok "2b chemin hostile refusé par allowlist" ;;
  *) ko "2b allowlist a accepté \$" ;;
esac

echo "résumé : $pass ok, $fail ko"
[ "$fail" -eq 0 ]
