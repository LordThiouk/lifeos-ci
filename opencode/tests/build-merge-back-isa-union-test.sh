#!/usr/bin/env bash
# Merge-back : union des preuves Verification quand deux features écrivent
# des ISC différentes au même endroit, plus l'en-tête (updated, isa_stamp)
# modifié des deux côtés. Un conflit de fichier de code reste un arrêt.
# ISA créée et preuves écrites uniquement via ISATool. Aucune ISC cochée.
set -euo pipefail
here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
root=$(cd "$here/.." && pwd)
plan="$root/build-parallel-plan.sh"
merge="$root/build-merge-back.sh"
isatool="$here/fixtures/human-tick-isatool/ISATool.ts"
fail() { echo "FAIL: $*" >&2; exit 1; }

command -v bun >/dev/null 2>&1 || fail "bun requis pour ISATool"
command -v python3 >/dev/null 2>&1 || fail "python3 requis"
[ -f "$isatool" ] || fail "ISATool fixture absent"
[ -x "$merge" ] || chmod +x "$merge" "$plan" 2>/dev/null || true

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

# Clé jetable, jamais un secret GitHub. ISATool lit le fichier sous HOME.
THOME="$tmp/home"
mkdir -p "$THOME/.claude/LIFEOS/MEMORY/STATE"
KEY=$(openssl rand -hex 32)
( umask 077; printf '%s' "$KEY" > "$THOME/.claude/LIFEOS/MEMORY/STATE/.isa-stamp-key" )
export HOME="$THOME"
export ISA_STAMP_KEY="$KEY"
export LIFEOS_ISATOOL="$isatool"

isatool_run() { bun "$isatool" "$@"; }

# Preuve assez longue pour ISATool (append n'exige pas le seuil tick, mais
# on écrit une phrase mesurable, distincte par ISC).
proof_line() {
  local isc=$1 feat=$2
  printf -- '- %s: preuve %s %s commande verte sortie mesurable' "$isc" "$feat" "$isc"
}

repo="$tmp/repo"
isa_rel="MEMORY/WORK/demo/ISA.md"
mkdir -p "$repo/MEMORY/WORK/demo"
git -C "$repo" init -q
git -C "$repo" config user.email t@t.t
git -C "$repo" config user.name t

isatool_run scaffold "$repo/$isa_rel" --slug demo \
  --goal "union merge-back des preuves Verification" --title "demo" >/dev/null
isatool_run append "$repo/$isa_rel" --section Features --text "$(cat <<'EOF'
### F2 · Beta

- [ ] ISC-7: sept [preuve: t]
- [ ] ISC-8: huit [preuve: t]
- [ ] ISC-9: neuf [preuve: t]

### F3 · Gamma

- [ ] ISC-10: dix [preuve: t]
- [ ] ISC-11: onze [preuve: t]
- [ ] ISC-12: douze [preuve: t]

### F4 · Delta

- [ ] ISC-13: treize [preuve: t]
EOF
)" >/dev/null
# Aucune ISC cochée dans la fixture.
grep -q '\- \[x\]' "$repo/$isa_rel" && fail "fixture a une ISC cochée"
isatool_run verify "$repo/$isa_rel" >/dev/null || fail "ISA initiale non vérifiable"

echo base > "$repo/code.txt"
git -C "$repo" add .
git -C "$repo" commit -q -m init
git -C "$repo" branch -M feature/pr
parent=$(git -C "$repo" rev-parse HEAD)

b2=$("$plan" branch-name --isa "$repo/$isa_rel" --feature F2 --run-id union1)
b3=$("$plan" branch-name --isa "$repo/$isa_rel" --feature F3 --run-id union1)
b4=$("$plan" branch-name --isa "$repo/$isa_rel" --feature F4 --run-id union1)
git -C "$repo" branch "$b2" "$parent"
git -C "$repo" branch "$b3" "$parent"
git -C "$repo" branch "$b4" "$parent"

# F2 : preuves ISC-7 à 9
git -C "$repo" checkout -q "$b2"
isatool_run append "$repo/$isa_rel" --section Verification --text "$(
  proof_line ISC-7 F2; echo
  proof_line ISC-8 F2; echo
  proof_line ISC-9 F2
)" >/dev/null
git -C "$repo" add "$isa_rel" && git -C "$repo" commit -q -m f2
f2_isa=$(git -C "$repo" show "HEAD:$isa_rel")

# F3 : preuves ISC-10 à 12, même point d'insertion, en-tête recalculé
git -C "$repo" checkout -q "$b3"
isatool_run append "$repo/$isa_rel" --section Verification --text "$(
  proof_line ISC-10 F3; echo
  proof_line ISC-11 F3; echo
  proof_line ISC-12 F3
)" >/dev/null
git -C "$repo" add "$isa_rel" && git -C "$repo" commit -q -m f3
f3_isa=$(git -C "$repo" show "HEAD:$isa_rel")

# F4 : une preuve de plus, pour vérifier que le merge-back continue après l'union
git -C "$repo" checkout -q "$b4"
isatool_run append "$repo/$isa_rel" --section Verification --text "$(proof_line ISC-13 F4)" >/dev/null
git -C "$repo" add "$isa_rel" && git -C "$repo" commit -q -m f4

# Précondition : git brut bute sur ISA.md après F2, comme le run 53272230738.
git -C "$repo" checkout -q feature/pr
git -C "$repo" merge --no-ff --no-edit -m "merge f2" "$b2" >/dev/null
set +e
git -C "$repo" merge --no-ff --no-edit -m "merge f3" "$b3" >/tmp/union-raw-merge.txt 2>&1
raw_rc=$?
set -e
[ "$raw_rc" -ne 0 ] || fail "précondition : merge git F3 aurait dû conflictuer"
grep -q 'CONFLICT (content): Merge conflict in MEMORY/WORK/demo/ISA.md' /tmp/union-raw-merge.txt \
  || fail "précondition : conflit ISA.md absent"
conflicted=$(git -C "$repo" diff --name-only --diff-filter=U)
[ "$conflicted" = "$isa_rel" ] || fail "précondition : fichiers en conflit=$conflicted"
python3 - "$repo/$isa_rel" <<'PY' || fail "précondition : conflit hors en-tête/Verification"
import sys
text = open(sys.argv[1], encoding="utf-8").read()
assert "<<<<<<<" in text
# Deux zones : en-tête updated/isa_stamp, et preuves Verification.
assert text.count("<<<<<<<") == 2, text.count("<<<<<<<")
head, _, rest = text.partition("<<<<<<<")
assert "updated:" in text.split("<<<<<<<", 1)[1].split(">>>>>>>", 1)[0]
assert "isa_stamp:" in text.split("<<<<<<<", 1)[1].split(">>>>>>>", 1)[0]
ver = text.split("## Verification", 1)[1]
assert "<<<<<<<" in ver
assert "ISC-7:" in ver and "ISC-10:" in ver
PY
git -C "$repo" merge --abort
git -C "$repo" reset --hard "$parent" >/dev/null

# Merge-back F2 puis F3 puis F4 : l'union doit garder toutes les preuves.
set +e
out=$("$merge" merge --repo-dir "$repo" --pr-branch feature/pr --order "F2,F3,F4" \
  --run-id union1 --isa "$repo/$isa_rel" --no-push 2>"$tmp/merge.err")
rc=$?
set -e
[ "$rc" -eq 0 ] || fail "merge-back F2/F3/F4 exit=$rc (attendu 0) stderr=$(cat "$tmp/merge.err")"
printf '%s\n' "$out" > "$tmp/merge.out"
grep -q 'FINAL_SHA=' "$tmp/merge.out" || fail "FINAL_SHA absent"
grep -q 'MERGED .*(F2)' "$tmp/merge.out" || fail "F2 non fusionné"
grep -q 'MERGED .*(F3)' "$tmp/merge.out" || fail "F3 non fusionné"
grep -q 'MERGED .*(F4)' "$tmp/merge.out" || fail "F4 non fusionné (chaîne arrêtée trop tôt)"
grep -q 'UNION isa=MEMORY/WORK/demo/ISA.md feature=F3' "$tmp/merge.out" \
  || fail "union F3 absente"

merged="$repo/$isa_rel"
isatool_run verify "$merged" >/dev/null || fail "isa_stamp invalide après union"

# Chaque preuve exacte est présente une seule fois ; aucune réécriture.
python3 - "$merged" <<'PY' || fail "union des preuves incorrecte"
import sys
text = open(sys.argv[1], encoding="utf-8").read()
assert "- [x]" not in text and "- [X]" not in text, "une ISC a été cochée"
ver = text.split("## Verification", 1)[1]
expected = [
    "- ISC-7: preuve F2 ISC-7 commande verte sortie mesurable",
    "- ISC-8: preuve F2 ISC-8 commande verte sortie mesurable",
    "- ISC-9: preuve F2 ISC-9 commande verte sortie mesurable",
    "- ISC-10: preuve F3 ISC-10 commande verte sortie mesurable",
    "- ISC-11: preuve F3 ISC-11 commande verte sortie mesurable",
    "- ISC-12: preuve F3 ISC-12 commande verte sortie mesurable",
    "- ISC-13: preuve F4 ISC-13 commande verte sortie mesurable",
]
for line in expected:
    n = ver.splitlines().count(line)
    assert n == 1, f"{line!r} count={n}"
# Pas de marqueur de conflit résiduel
assert "<<<<<<<" not in text and ">>>>>>>" not in text
# En-tête recalculé : updated et isa_stamp présents, progress inchangé (rien coché)
fm = text.split("---", 2)[1]
assert "\nupdated:" in fm or fm.startswith("updated:")
assert "isa_stamp: hmac-sha256:" in fm
assert "progress: 0/7" in fm
PY

# L'en-tête n'est pas une copie d'un seul côté : ISATool a recalculé le tampon.
printf '%s\n' "$f2_isa" > "$tmp/f2.md"
printf '%s\n' "$f3_isa" > "$tmp/f3.md"
python3 - "$merged" "$tmp/f2.md" "$tmp/f3.md" <<'PY' || fail "updated/isa_stamp choisis à la main"
import sys, re
def field(text, name):
    m = re.search(rf'^{name}:\s*(\S+)', text, re.M)
    assert m, name
    return m.group(1)
merged, f2, f3 = (open(p, encoding="utf-8").read() for p in sys.argv[1:])
assert field(merged, "isa_stamp") != field(f2, "isa_stamp")
assert field(merged, "isa_stamp") != field(f3, "isa_stamp")
assert field(merged, "updated")
PY

# --- conflit de code : arrêt, pas d'union ---
git -C "$repo" checkout -q feature/pr
git -C "$repo" reset --hard "$parent" >/dev/null
c1=$("$plan" branch-name --isa "$repo/$isa_rel" --feature F2 --run-id code1)
c2=$("$plan" branch-name --isa "$repo/$isa_rel" --feature F3 --run-id code1)
git -C "$repo" branch "$c1" "$parent"
git -C "$repo" branch "$c2" "$parent"
git -C "$repo" checkout -q "$c1"
echo from-f2 > "$repo/code.txt"
git -C "$repo" add code.txt && git -C "$repo" commit -q -m code-f2
git -C "$repo" checkout -q "$c2"
echo from-f3 > "$repo/code.txt"
git -C "$repo" add code.txt && git -C "$repo" commit -q -m code-f3
git -C "$repo" checkout -q feature/pr
set +e
"$merge" merge --repo-dir "$repo" --pr-branch feature/pr --order "F2,F3" \
  --run-id code1 --isa "$repo/$isa_rel" --no-push \
  >"$tmp/code.out" 2>"$tmp/code.err"
crc=$?
set -e
[ "$crc" -eq 10 ] || fail "conflit code exit=$crc (attendu 10)"
grep -q CONFLICT "$tmp/code.err" || fail "message CONFLICT absent pour code"
grep -q '<<<<<<<' "$repo/code.txt" && fail "conflit code laissé en cours (merge non abort)"
# F2 a été fusionné ; F3 s'arrête. Pas d'union, pas de marqueurs, arbre propre.
git -C "$repo" diff --quiet || fail "arbre sale après conflit code"
[ "$(cat "$repo/code.txt")" = "from-f2" ] || fail "code.txt a pris le côté F3 ou a été résolu automatiquement"
if git -C "$repo" merge --abort >/dev/null 2>&1; then
  fail "merge encore en cours après conflit code"
fi

echo "PASS build-merge-back-isa-union-test"
