#!/usr/bin/env bash
# Verdict final séparé : tests bruts coupés -> BLOCK explicite, ancien PASS
# préservé sans rebuild ; fail explicite -> BLOCK ; absence de verdict -> note
# à côté d'un PASS intact.
set -euo pipefail
here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
root=$(cd "$here/../.." && pwd)
wf="$root/.github/workflows/_agent-run.yml"
V="$root/opencode/verify-verdict.sh"
S="$root/opencode/isa-features.sh"

T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT
pass=0; fail=0
ok() { echo "ok $1"; pass=$((pass + 1)); }
ko() { echo "ko $1"; fail=$((fail + 1)); }
eq() { [ "$1" = "$2" ] && ok "$3" || ko "$3 (attendu [$2], obtenu [$1])"; }

python3 - "$wf" "$T/finalize-verdict.sh" <<'PY'
import sys, yaml
y = yaml.safe_load(open(sys.argv[1]))
for s in y["jobs"]["finalize"]["steps"]:
    if "Verdict final" in (s.get("name") or ""):
        open(sys.argv[2], "w").write(s["run"])
        break
else:
    raise SystemExit("step Verdict final introuvable")
PY
script="$T/finalize-verdict.sh"

ws="$T/ws"
repo="$ws/target"
mkdir -p "$repo"
cat > "$repo/ISA.md" <<'ISA'
## Features

### F1 · première

- [x] **ISC-1** — un
- [x] **ISC-2** — deux
- [x] **ISC-3** — trois
ISA
printf 'app\n' > "$repo/app.txt"
git -C "$repo" init -q
git -C "$repo" config user.email t@t.t
git -C "$repo" config user.name t
git -C "$repo" add -A
git -C "$repo" commit -qm init
sha=$(git -C "$repo" rev-parse HEAD)
hash=$(bash "$S" hash "$repo/ISA.md" --feature F1 --repo "$repo")

setup_case() {
  CASE=$1
  RT="$T/rt-$CASE"
  rm -rf "$RT"
  mkdir -p "$RT/oc/verdict-cache" "$RT/pub"
  : > "$RT/summary.md"
}
seed_pass() {
  bash "$V" put --cache-dir "$RT/oc/verdict-cache" --isa "$repo/ISA.md" \
    --feature F1 --role code-review --files-hash "$hash" --verdict PASS \
    --sha "$sha" --model m >/dev/null
}
vfile() { find "$RT/oc/verdict-cache/verdicts" -name 'code-review.json' -print -quit 2>/dev/null || true; }
ffile() { find "$RT/oc/verdict-cache/verdicts" -name 'code-review.failure.json' -print -quit 2>/dev/null || true; }
execute() {
  set +e
  OUT=$(cd "$ws" && env -i PATH="$PATH" HOME="$HOME" GIT_TERMINAL_PROMPT=0 \
    TOOLS_DIR="$root" GITHUB_WORKSPACE="$ws" RUNNER_TEMP="$RT" \
    GITHUB_STEP_SUMMARY="$RT/summary.md" \
    IN_ISA=ISA.md IN_FEATURE=F1 IN_AGENT=code-review TARGET_AGENT=Forge \
    CHAIN_PHASE=verify READ_ONLY_TARGET=true \
    FINAL_STATE_BRANCH="verify/ISA/F1/code-review" \
    FINAL_TARGET_SHA="$sha" CI_TOKEN=x \
    FINAL_OC_STATUS=ok FINAL_OC_MODEL=opencode/test FINAL_OC_VERDICT=pass \
    FINAL_RUN_RESULT=success FINAL_RAW_APPLIES=true FINAL_RAW_COMPLETED=true \
    FINAL_RAW_GATE=PASS FINAL_RAW_RESULT=success FINAL_RAW_ARCHIVE=ok \
    "$@" bash "$script" 2>&1)
  RC=$?
  set -e
}

# 1. Tests bruts coupés par la limite : ancien PASS intact + note d'échec.
setup_case raw-cut-preserve
seed_pass
vf=$(vfile)
before=$(sha256sum "$vf" | awk '{print $1}')
execute FINAL_RAW_COMPLETED=false FINAL_RAW_GATE='' FINAL_RAW_RESULT=failure
eq "$RC" "0" "1a coupure limite -> step non bloquant pour le cache"
eq "$(sha256sum "$vf" | awk '{print $1}')" "$before" "1b ancien PASS non modifié"
eq "$(bash "$V" get --cache-dir "$RT/oc/verdict-cache" --isa "$repo/ISA.md" \
  --feature F1 --role code-review --files-hash "$hash")" "PASS" "1c get relit PASS"
ff=$(ffile)
eq "$(jq -r '.reason' "$ff")" "BLOCK tests bruts non terminés (limite)" "1d note raison limite"
eq "$(jq -r '.status' "$ff")" "ok" "1e note statut"
case "$OUT" in *"verdict=BLOCK"*) ok "1f sortie publique BLOCK" ;; *) ko "1f sortie publique sans BLOCK" ;; esac

# 2. Coupure sans ancien PASS : BLOCK explicite avec la raison limite.
setup_case raw-cut-block
execute FINAL_RAW_COMPLETED=false FINAL_RAW_GATE='' FINAL_RAW_RESULT=failure
vf=$(vfile)
eq "$(jq -r '.verdict' "$vf")" "BLOCK" "2a aucun ancien PASS -> BLOCK"
eq "$(jq -r '.reason' "$vf")" "BLOCK tests bruts non terminés (limite)" "2b raison limite"
[ ! -f "$(ffile)" ] && ok "2c pas de note failure adjacente" || ko "2c note failure inattendue"

# 3. Porte des tests bruts rouge : BLOCK explicite remplace l'ancien PASS.
setup_case raw-gate-block
seed_pass
execute FINAL_RAW_GATE=BLOCK FINAL_RAW_RESULT=failure
vf=$(vfile)
eq "$(jq -r '.verdict' "$vf")" "BLOCK" "3a porte rouge -> BLOCK"
case "$(jq -r '.reason' "$vf")" in
  *"porte sortie brute des tests en échec"*) ok "3b raison porte brute" ;;
  *) ko "3b raison porte brute absente" ;;
esac
[ ! -f "$(ffile)" ] && ok "3c pas de note failure" || ko "3c note failure inattendue"

# 4. Verdict relecteur fail explicite : BLOCK, jamais une note sans verdict.
setup_case reviewer-fail
seed_pass
execute FINAL_OC_VERDICT=fail FINAL_OC_STATUS=verdict_fail FINAL_RUN_RESULT=failure
vf=$(vfile)
eq "$(jq -r '.verdict' "$vf")" "BLOCK" "4a fail explicite -> BLOCK"
eq "$(jq -r '.reason' "$vf")" "verdict déclaré fail" "4b raison fail explicite"
[ ! -f "$(ffile)" ] && ok "4c pas de note failure" || ko "4c note failure inattendue"

# 5. Échec sans verdict : ancien PASS intact, note à côté, jamais de relance.
setup_case no-verdict
seed_pass
vf=$(vfile)
before=$(sha256sum "$vf" | awk '{print $1}')
execute FINAL_OC_VERDICT='' FINAL_OC_STATUS=quota FINAL_RUN_RESULT=failure \
  FINAL_RAW_COMPLETED=false FINAL_RAW_RESULT=failure
eq "$RC" "0" "5a échec sans verdict -> step non bloquant"
eq "$(sha256sum "$vf" | awk '{print $1}')" "$before" "5b ancien PASS non modifié"
ff=$(ffile)
eq "$(jq -r '.reason' "$ff")" "échec sans verdict (status=quota)" "5c note sans verdict"
case "$OUT" in *"verdict=absent"*"statut=quota"*) ok "5d sortie publique absente+quota" ;; *) ko "5d sortie publique absente+quota manquante" ;; esac

# 6. Archivage des tests bruts KO mais tests + porte PASS : verdict relecteur
# conservé (PASS), mention explicite, jamais « tests bruts en échec ».
setup_case raw-archive-ko
execute FINAL_RAW_RESULT=failure FINAL_RAW_ARCHIVE=failed
vf=$(vfile)
eq "$RC" "0" "6a archivage KO + tests OK -> step non bloquant"
eq "$(jq -r '.verdict' "$vf")" "PASS" "6b verdict PASS conservé"
eq "$(jq -r '.reason' "$vf")" "archive raw-tests impossible" "6c mention archive impossible"
case "$(jq -r '.reason' "$vf")" in
  *"tests bruts en échec"*) ko "6d raison tests en échec interdite" ;;
  *) ok "6d jamais tests bruts en échec" ;;
esac
case "$OUT" in
  *"verdict=PASS"*"raison=archive-impossible"*) ok "6e sortie publique PASS + archive-impossible" ;;
  *) ko "6e sortie publique PASS + archive-impossible absente : $OUT" ;;
esac

# 7. Archivage KO + verdict relecteur fail : BLOCK inchangé avec les deux mentions.
setup_case raw-archive-ko-fail
execute FINAL_OC_VERDICT=fail FINAL_OC_STATUS=verdict_fail FINAL_RUN_RESULT=failure \
  FINAL_RAW_RESULT=failure FINAL_RAW_ARCHIVE=failed
vf=$(vfile)
eq "$(jq -r '.verdict' "$vf")" "BLOCK" "7a fail relecteur -> BLOCK"
eq "$(jq -r '.reason' "$vf")" "verdict déclaré fail ; archive raw-tests impossible" "7b raisons fail + archive"
case "$(jq -r '.reason' "$vf")" in
  *"tests bruts en échec"*) ko "7c raison tests en échec interdite" ;;
  *) ok "7c jamais tests bruts en échec" ;;
esac

# 8. Outils d'archivage présents dans le job raw-tests, mêmes versions/sommes que opencode.
if python3 - "$wf" <<'PY'
import sys, yaml
y = yaml.safe_load(open(sys.argv[1]))
raw = y["jobs"]["raw-tests"]["steps"]
run_txt = "\n".join(s.get("run", "") for s in raw)
for needle in ("GITLEAKS_VERSION", "GITLEAKS_SHA256", "$TOOLS_DIR/opencode/gitleaks",
               "AGE_VERSION", "AGE_SHA256", "/usr/local/bin/age"):
    assert needle in run_txt, "outil d'archivage raw-tests absent : %r" % needle
assert y["jobs"]["raw-tests"]["outputs"]["archive"], "output archive manquant"
PY
then ok "8 outils d'archivage raw-tests + output archive"
else ko "8 outils d'archivage raw-tests"
fi

echo "résumé : $pass ok, $fail ko"
[ "$fail" -eq 0 ]
