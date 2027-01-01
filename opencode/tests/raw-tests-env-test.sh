#!/usr/bin/env bash
# Tests de l'environnement de test partagé run/raw-tests et de la détection des
# tests sautés (seuls ou au-delà du relecteur).
set -uo pipefail
HERE=$(cd "$(dirname "$0")" && pwd)
S="$HERE/../verify-raw-tests.sh"
ENVSH="$HERE/../test-env.sh"
COUNTS="$HERE/../raw-test-counts.py"
ROOT=$(cd "$HERE/../.." && pwd)
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
pass=0; fail=0
ok() { echo "ok $1"; pass=$((pass + 1)); }
ko() { echo "ko $1"; fail=$((fail + 1)); }
eq() { if [ "$1" = "$2" ]; then ok "$3"; else ko "$3 (attendu [$2], obtenu [$1])"; fi; }

mklog() {
  local out=$1; shift
  { printf '### verify-test-cmd: %s\n' "$1"; shift; printf '%s\n' "$@"; printf '### rc=0\n'; } > "$out"
}

# --- 1. Commande uniquement sautée : BLOCK explicite ---
mklog "$T/only-skip.log" pytest \
  '============================= test session starts ==============================' \
  '============================== 2 skipped in 0.05s ==============================='
out=$(bash "$S" gate --log "$T/only-skip.log" 2>&1); rc=$?
eq "$rc" "1" "1a skips seuls -> code 1"
case "$out" in
  "BLOCK tests sautés (environnement incomplet)") ok "1b message BLOCK explicite" ;;
  *) ko "1b [$out]" ;;
esac

# --- 2. passed + skips : PASS sans référence, BLOCK si > relecteur, PASS si = ---
mklog "$T/mixed.log" pytest \
  '============================= test session starts ==============================' \
  '============================== 1 passed, 2 skipped in 0.05s ==============================='
out=$(bash "$S" gate --log "$T/mixed.log" 2>&1); rc=$?
eq "$rc" "0" "2a skips avec passed sans référence -> PASS"
ref=$(bash "$S" counts --format ref --log "$T/mixed.log")
out=$(bash "$S" gate --log "$T/mixed.log" --reference-counts "$ref" 2>&1); rc=$?
eq "$rc" "0" "2b mêmes skips que le relecteur -> PASS"
ref0="${ref%:*}:0"
out=$(bash "$S" gate --log "$T/mixed.log" --reference-counts "$ref0" 2>&1); rc=$?
eq "$rc" "1" "2c plus de skips que le relecteur -> BLOCK"
case "$out" in
  "BLOCK tests sautés (environnement incomplet)") ok "2d message BLOCK explicite (dépassement)" ;;
  *) ko "2d [$out]" ;;
esac
printf '%s\n' "$ref" > "$T/ref.txt"
out=$(bash "$S" gate --log "$T/mixed.log" --reference "$T/ref.txt" 2>&1); rc=$?
eq "$rc" "0" "2e référence fichier identique -> PASS"
out=$(bash "$S" gate --log "$T/mixed.log" --reference "$T/mixed.log" 2>&1); rc=$?
eq "$rc" "0" "2f référence log brut identique -> PASS"

# --- 3. Compteurs par outil ---
tot() {
  local f=$1
  python3 -I "$COUNTS" totals --log "$f"
}
mklog "$T/flutter.log" 'flutter test' \
  '00:01 +2 ~1: Some tests skipped.'
eq "$(tot "$T/flutter.log")" "passed=2 failed=0 skipped=1" "3a compteurs flutter"
mklog "$T/cargo.log" 'cargo test' \
  'test result: ok. 3 passed; 0 failed; 1 ignored; 0 measured; 0 filtered out; finished in 0.01s'
eq "$(tot "$T/cargo.log")" "passed=3 failed=0 skipped=1" "3b compteurs cargo"
mklog "$T/bun.log" 'bun test' ' 3 pass' ' 1 skip' ' 0 fail'
eq "$(tot "$T/bun.log")" "passed=3 failed=0 skipped=1" "3c compteurs bun"
mklog "$T/php.log" 'phpunit' 'Tests: 3, Assertions: 4, Skipped: 1.'
eq "$(tot "$T/php.log")" "passed=2 failed=0 skipped=1" "3d compteurs phpunit"
eq "$(bash "$S" counts --log "$T/mixed.log")" "passed=1 failed=0 skipped=2" "3e sous-commande counts"

# --- 4. Publication publique : champs compteurs autorisés ---
out=$(bash -c '. "$1/opencode/public-log.sh"; _pub_field passed=12' _ "$ROOT")
eq "$out" "passed=12" "4a champ public passed"
out=$(bash -c '. "$1/opencode/public-log.sh"; _pub_field failed=2' _ "$ROOT")
eq "$out" "failed=2" "4b champ public failed"
out=$(bash -c '. "$1/opencode/public-log.sh"; _pub_field skipped=3' _ "$ROOT")
eq "$out" "skipped=3" "4c champ public skipped"

# --- 5. Workflow : même environnement dans run et raw-tests ---
python3 - "$ROOT/.github/workflows/_agent-run.yml" <<'PY' || ko "5 workflow raw-tests incomplet"
import re, sys, yaml
y = yaml.safe_load(open(sys.argv[1], encoding="utf-8"))
run = y["jobs"]["run"]
raw = y["jobs"]["raw-tests"]

def by_name(job, needle):
    hits = [s for s in job["steps"] if needle in str(s.get("name", ""))]
    assert hits, "étape absente : %s" % needle
    return hits

# Script partagé pour uv / ffmpeg / bun dans les deux jobs
for job, label in ((run, "run"), (raw, "raw-tests")):
    names = " ".join(str(s.get("name", "")) for s in job["steps"])
    assert "Détecter le type de dépôt" in names, "%s : détection dépôt absente" % label
    assert "Installer Flutter 3.44.9" in names, "%s : Flutter absent" % label
    assert "Version de ffmpeg déclarée par le produit" in names, "%s : ffmpeg version absent" % label
    assert "Cache du ffmpeg déclaré (lecture" in names, "%s : cache ffmpeg lecture absent" % label
    assert "Compiler le ffmpeg déclaré" in names, "%s : compilation ffmpeg absente" % label
    assert "Cache du ffmpeg déclaré (écriture" in names, "%s : cache ffmpeg écriture absent" % label
    assert "Installer ffmpeg" in names, "%s : installation ffmpeg absente" % label
    assert "oven-sh/setup-bun@v2" in yaml.dump(job), "%s : setup-bun absent" % label
    assert "test-env.sh" in yaml.dump(job), "%s : script d'environnement partagé absent" % label
    assert "ffmpeg-produit.sh" in yaml.dump(job), "%s : détection ffmpeg produit absente" % label
    assert "hf-corpus.sh" in yaml.dump(job), "%s : corpus HF absent" % label
    assert "expose-rust.sh" in yaml.dump(job), "%s : Rust absent" % label

fl = by_name(raw, "Installer Flutter 3.44.9")[0]
assert fl.get("uses", "").startswith("subosito/flutter-action@"), "raw-tests : action Flutter attendue"
assert str(fl.get("with", {}).get("flutter-version")) == "3.44.9", "raw-tests : version Flutter divergente"

run_read = by_name(run, "Cache du ffmpeg déclaré (lecture")[0]
raw_read = by_name(raw, "Cache du ffmpeg déclaré (lecture")[0]
def key_norm(k):
    return re.sub(r"steps\.[^.]+\.", "steps.X.", str(k))
assert "ffmpeg-produit-v1-" in str(run_read.get("with", {}).get("key", ""))
assert key_norm(run_read.get("with", {}).get("key")) == key_norm(raw_read.get("with", {}).get("key")), \
    "clé de cache ffmpeg divergente entre run et raw-tests"
for job, label in ((run, "run"), (raw, "raw-tests")):
    save = by_name(job, "Cache du ffmpeg déclaré (écriture")[0]
    assert "cache-primary-key" in str(save.get("with", {}).get("key", "")), \
        "%s : clé de cache écriture divergente" % label

raw_steps = raw["steps"]
names = [str(s.get("name", "")) for s in raw_steps]
def pos(needle):
    return next(i for i, n in enumerate(names) if needle in n)
assert pos("Détecter le type de dépôt") < pos("Installer Flutter 3.44.9") < pos("Version de ffmpeg")
assert pos("Cache du ffmpeg déclaré (lecture") < pos("Compiler le ffmpeg déclaré")
assert pos("Compiler le ffmpeg déclaré") < pos("Installer ffmpeg")
assert pos("Installer ffmpeg") < pos("Installer bun (job tests bruts)")
assert pos("Exposer bun") < pos("Tests bruts (verify, mécanique)")

# Compteurs publiés et référence relecteur transmise
raw_pub = by_name(raw, "Tests bruts (verify, mécanique)")[0]["run"]
for needle in ("counts", "passed=", "failed=", "skipped="):
    assert needle in raw_pub, "raw-tests : publication %s absente" % needle
assert "RAW_TESTS_REVIEWER_COUNTS" in raw.get("env", {}), "raw-tests : référence relecteur absente de env"
gate = by_name(raw, "Porte sortie brute des tests")[0]["run"]
assert "--reference-counts" in gate and "RAW_TESTS_REVIEWER_COUNTS" in gate, "raw-tests : référence non transmise à la porte"
assert "reviewer_counts" in run.get("outputs", {}), "run : output reviewer_counts absent"
assert any(str(s.get("id", "")) == "reviewer_counts" for s in run["steps"]), "run : étape compteurs relecteur absente"
PY

# --- 6. Script partagé : erreurs d'usage et options réseau ---
bash "$ENVSH" inconnu >/dev/null 2>&1; rc=$?
eq "$rc" "2" "6a commande inconnue refusée"
bash "$ENVSH" ffmpeg-build v s >/dev/null 2>&1; rc=$?
eq "$rc" "2" "6b arguments ffmpeg-build manquants refusés"
grep -q 'Acquire::http::Timeout=30' "$ENVSH" && grep -q 'Acquire::Retries=2' "$ENVSH" \
  && ok "6c délais réseau apt bornés" || ko "6c options apt absentes"
if grep -q -- '-qq' "$ENVSH"; then ko "6d -qq interdit"; else ok "6d sortie apt non muette"; fi

echo "résumé : $pass ok, $fail ko"
[ "$fail" -eq 0 ]
