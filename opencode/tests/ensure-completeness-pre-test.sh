#!/usr/bin/env bash
# Tests génériques de opencode/ensure-completeness-pre.sh (étape 1) :
#   - carry absent      → étape 1 signée, puis étape 2 (vera) → préflight serena OK
#   - carry périmé      → étape 1 réévaluée/signée, étape 2 re-signée → préflight OK
#   - carry valide      → étape 1 conservée telle quelle (aucune réécriture)
#   - CheckCompleteness → échec : étape 1 non signée, arrêt propre
# Mocks FullRunCarry/CheckCompleteness : 0 lifeos, 0 réseau, noms inventés.
set -euo pipefail
here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
root=$(cd "$here/../.." && pwd)
ensure="$root/opencode/ensure-completeness-pre.sh"
sign_vera="$root/opencode/sign-vera-carry.mjs"

fail() { echo "FAIL: $*" >&2; exit 1; }
ok() { echo "ok: $*"; }

command -v bun >/dev/null 2>&1 || fail "bun requis"
[ -f "$ensure" ] || fail "script absent : $ensure"
[ -f "$sign_vera" ] || fail "script absent : $sign_vera"

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
mkdir -p "$tmp/work" "$tmp/home"

ISA="$tmp/work/ISA.md"
printf '# ISA inventée\n- [ ] **ISC-1** — critère inventé\n' > "$ISA"

# CheckCompleteness déterministe simulé.
cat > "$tmp/CheckCompleteness.ts" <<'TS'
if (process.env.MOCK_COMPLETENESS_FAIL === "1") {
  console.error("gaps simulés");
  process.exit(2);
}
console.log("completeness simulée : pass");
TS

# FullRunCarry simulé : store fichier + carry à côté de l'ISA.
cat > "$tmp/FullRunCarry.ts" <<'TS'
import { existsSync, readFileSync, writeFileSync } from "node:fs";
import { dirname, join } from "node:path";

const STORE = process.env.MOCK_CARRY_STORE!;
const FP = process.env.MOCK_FP!;
const SHA = process.env.MOCK_SHA!;

export function fingerprintOfIsaFile(_isa: string) {
  return FP;
}
export function repoHead(_isa: string) {
  return SHA;
}
export function readAllSignedSteps(_isa: string) {
  if (process.env.MOCK_STALE === "1") return null; // simule loadVerified (export non ancêtre)
  if (!existsSync(STORE)) return null;
  return JSON.parse(readFileSync(STORE, "utf8"));
}
export function exportCarry(isa: string, steps: Record<string, unknown>) {
  const out: Record<string, unknown> = {};
  for (const [id, raw] of Object.entries(steps)) {
    const r = raw as Record<string, unknown>;
    out[id] = {
      status: r.status,
      at: r.at,
      fp: r.fp,
      scope_fp: r.fp,
      ...(r.sha !== undefined ? { sha: r.sha } : {}),
    };
  }
  writeFileSync(STORE, JSON.stringify(out));
  writeFileSync(join(dirname(isa), "fullrun-carry.json"), JSON.stringify({ payload: { steps: out }, sig: "mock" }));
  return true;
}
TS

# Préflight serena simulé : étapes 1 ET 2 signées sur l'empreinte courante.
cat > "$tmp/prove.mjs" <<'JS'
import { readFileSync } from "node:fs";
const d = JSON.parse(readFileSync(process.env.MOCK_CARRY_STORE, "utf8"));
const fp = process.env.MOCK_FP;
const good = (r) => r && (r.status === "pass" || r.status === "skipped") && (r.scope_fp ?? r.fp) === fp;
process.exit(good(d["1"]) && good(d["2"]) ? 0 : 2);
JS

export LIFEOS_CARRY_TS="$tmp/FullRunCarry.ts"
export MOCK_CARRY_STORE="$tmp/steps.json"
export MOCK_FP="1111111111111111111111111111111111111111111111111111111111111111"
export MOCK_SHA="2222222222222222222222222222222222222222"

run_ensure() {
  HOME="$tmp/home" bash "$ensure" \
    --isa "$ISA" --check-ts "$tmp/CheckCompleteness.ts" --carry-ts "$tmp/FullRunCarry.ts"
}
run_vera() {
  HOME="$tmp/home" LIFEOS_CARRY_TS="$tmp/FullRunCarry.ts" bun "$sign_vera" --isa "$ISA" --step 2
}
prove() { MOCK_FP="$MOCK_FP" MOCK_CARRY_STORE="$MOCK_CARRY_STORE" bun "$tmp/prove.mjs"; }

# 1) Carry absent : étape 1 signée puis étape 2 → préflight serena OK.
rm -f "$MOCK_CARRY_STORE" "$tmp/work/fullrun-carry.json"
out=$(run_ensure)
echo "$out" | grep -q '"ok":true' || fail "absent: $out"
echo "$out" | grep -q '"wrote":true' || fail "absent wrote: $out"
python3 - "$MOCK_CARRY_STORE" "$MOCK_FP" <<'PY'
import json, sys
d = json.load(open(sys.argv[1]))
assert list(d) == ["1"], d
assert d["1"]["status"] == "pass" and d["1"]["scope_fp"] == sys.argv[2], d
PY
out=$(run_vera)
echo "$out" | grep -q '"ok":true' || fail "vera absent: $out"
python3 - "$MOCK_CARRY_STORE" "$MOCK_FP" <<'PY'
import json, sys
d = json.load(open(sys.argv[1]))
assert "1" in d and "2" in d, d
assert d["1"]["status"] == "pass" and d["2"]["status"] == "pass", d
PY
prove || fail "préflight serena après carry absent"
ok "carry absent → étapes 1 et 2 signées, préflight serena OK"

# 2) Carry périmé / non vérifiable : étape 1 réévaluée et signée, puis étape 2 → préflight OK.
python3 - "$MOCK_CARRY_STORE" <<'PY'
import json, sys
old = {
  "1": {"status": "pass", "at": "2020-01-01T00:00:00Z", "fp": "old", "scope_fp": "old", "sha": "oldsha"},
  "2": {"status": "pass", "at": "2020-01-01T00:00:00Z", "fp": "old", "scope_fp": "old", "sha": "oldsha"},
}
open(sys.argv[1], "w").write(json.dumps(old))
PY
out=$(MOCK_STALE=1 run_ensure)
echo "$out" | grep -q '"ok":true' || fail "stale: $out"
echo "$out" | grep -q '"wrote":true' || fail "stale wrote: $out"
python3 - "$MOCK_CARRY_STORE" "$MOCK_FP" <<'PY'
import json, sys
d = json.load(open(sys.argv[1]))
assert list(d) == ["1"], d
assert d["1"]["status"] == "pass" and d["1"]["scope_fp"] == sys.argv[2], d
assert d["1"]["at"] != "2020-01-01T00:00:00Z", d
PY
out=$(run_vera)
echo "$out" | grep -q '"ok":true' || fail "vera stale: $out"
prove || fail "préflight serena après carry périmé"
ok "carry périmé → étape 1 réévaluée, étape 2 signée, préflight serena OK"

# 3) Carry valide avec étape 1 déjà signée : rien n'est réécrit ni effacé.
python3 - "$MOCK_CARRY_STORE" "$MOCK_FP" "$MOCK_SHA" <<'PY'
import json, sys
fp, sha = sys.argv[2], sys.argv[3]
valid = {
  "1": {"status": "pass", "at": "2020-01-01T00:00:00Z", "fp": fp, "scope_fp": fp, "sha": sha},
  "2": {"status": "pass", "at": "2020-01-01T00:00:00Z", "fp": fp, "scope_fp": fp, "sha": sha},
}
open(sys.argv[1], "w").write(json.dumps(valid))
PY
before=$(cat "$MOCK_CARRY_STORE")
out=$(run_ensure)
echo "$out" | grep -q '"ok":true' || fail "valid: $out"
echo "$out" | grep -q '"wrote":false' || fail "valid wrote: $out"
echo "$out" | grep -q 'déjà ancrée' || fail "valid reason: $out"
out=$(run_vera)
echo "$out" | grep -q '"ok":true' || fail "valid vera: $out"
echo "$out" | grep -q '"wrote":false' || fail "valid vera wrote: $out"
after=$(cat "$MOCK_CARRY_STORE")
[ "$before" = "$after" ] || fail "carry valide modifié : $before → $after"
prove || fail "préflight serena carry valide"
ok "carry valide → étape 1 conservée, aucune réécriture"

# 4) CheckCompleteness en échec : étape 1 non signée, arrêt propre.
rm -f "$MOCK_CARRY_STORE" "$tmp/work/fullrun-carry.json"
rc=0
out=$(MOCK_COMPLETENESS_FAIL=1 run_ensure 2>&1) || rc=$?
[ "$rc" -ne 0 ] || fail "CheckCompleteness fail devrait arrêter (rc=$rc)"
echo "$out" | grep -q 'CheckCompleteness' || fail "message CheckCompleteness: $out"
[ ! -e "$MOCK_CARRY_STORE" ] || fail "étape 1 signée malgré CheckCompleteness en échec"
[ ! -e "$tmp/work/fullrun-carry.json" ] || fail "carry écrit malgré CheckCompleteness en échec"
prove 2>/dev/null && fail "préflight ne doit pas passer sans étape 1"
ok "CheckCompleteness en échec → étape 1 non signée, arrêt propre"

# 5) Carry avec étapes build 4–7 présentes (preuves build périmées/stales) :
#    sign-completeness-pre ne doit PAS ré-asserter 4–7 (sinon exportCarry refuse
#    via buildSignGuardError) et ne doit PAS mentir sur "clé d'empreinte ISA absente".
cat > "$tmp/FullRunCarryGuard.ts" <<'TS'
import { existsSync, readFileSync, writeFileSync } from "node:fs";
import { dirname, join } from "node:path";

const STORE = process.env.MOCK_CARRY_STORE!;
const FP = process.env.MOCK_FP!;
const SHA = process.env.MOCK_SHA!;

export function fingerprintOfIsaFile(_isa: string) { return FP; }
export function repoHead(_isa: string) { return SHA; }
export function readAllSignedSteps(_isa: string) {
  if (process.env.MOCK_STALE === "1") return null;
  if (!existsSync(STORE)) return null;
  return JSON.parse(readFileSync(STORE, "utf8"));
}
export function buildSignGuardError(_isa: string) {
  return process.env.MOCK_BUILD_GUARD || null;
}
export function exportCarry(isa: string, steps: Record<string, unknown>) {
  if (steps["4"] && process.env.MOCK_BUILD_GUARD) {
    // Simule le refus FullRunCarry quand l'étape 4 est ré-assertée avec garde build active.
    return false;
  }
  const out: Record<string, unknown> = {};
  for (const [id, raw] of Object.entries(steps)) {
    const r = raw as Record<string, unknown>;
    out[id] = {
      status: r.status,
      at: r.at,
      fp: r.fp,
      scope_fp: r.fp,
      ...(r.sha !== undefined ? { sha: r.sha } : {}),
    };
  }
  writeFileSync(STORE, JSON.stringify(out));
  writeFileSync(join(dirname(isa), "fullrun-carry.json"), JSON.stringify({ payload: { steps: out }, sig: "mock" }));
  return true;
}
TS
python3 - "$MOCK_CARRY_STORE" "$MOCK_FP" "$MOCK_SHA" <<'PY2'
import json, sys
fp, sha = sys.argv[2], sys.argv[3]
old = {
  "1": {"status": "pass", "at": "2020-01-01T00:00:00Z", "fp": "old", "scope_fp": "old", "sha": "oldsha"},
  "2": {"status": "pass", "at": "2020-01-01T00:00:00Z", "fp": "old", "scope_fp": "old", "sha": "oldsha"},
  "3": {"status": "pass", "at": "2020-01-01T00:00:00Z", "fp": "old", "scope_fp": "old", "sha": "oldsha"},
  "4": {"status": "pass", "at": "2020-01-01T00:00:00Z", "fp": "old", "scope_fp": "old", "sha": "oldsha"},
  "5": {"status": "pass", "at": "2020-01-01T00:00:00Z", "fp": "old", "scope_fp": "old", "sha": "oldsha"},
}
open(sys.argv[1], "w").write(json.dumps(old))
PY2
out=$(MOCK_BUILD_GUARD="preuves de build périmées (exit 144)" LIFEOS_CARRY_TS="$tmp/FullRunCarryGuard.ts" HOME="$tmp/home" bash "$ensure" --isa "$ISA" --check-ts "$tmp/CheckCompleteness.ts" --carry-ts "$tmp/FullRunCarryGuard.ts")
echo "$out" | grep -q '"ok":true' || fail "stale build guard: $out"
echo "$out" | grep -q '"wrote":true' || fail "stale build guard wrote: $out"
python3 - "$MOCK_CARRY_STORE" "$MOCK_FP" <<'PY2'
import json, sys
d = json.load(open(sys.argv[1]))
assert "4" not in d and "5" not in d, d
assert d["1"]["scope_fp"] == sys.argv[2], d
assert "2" in d and "3" in d, d
PY2
ok "carry avec étapes 4–7 périmées → étape 1 re-signée sans ré-asserter build"

# 6) Refus d'écriture réel : message exact (pas "clé absente" mensonger).
rm -f "$MOCK_CARRY_STORE" "$tmp/work/fullrun-carry.json"
cat > "$tmp/FullRunCarryRefuse.ts" <<'TS'
import { existsSync, readFileSync } from "node:fs";
const STORE = process.env.MOCK_CARRY_STORE!;
const FP = process.env.MOCK_FP!;
const SHA = process.env.MOCK_SHA!;
export function fingerprintOfIsaFile(_isa: string) { return FP; }
export function repoHead(_isa: string) { return SHA; }
export function readAllSignedSteps(_isa: string) {
  if (!existsSync(STORE)) return null;
  return JSON.parse(readFileSync(STORE, "utf8"));
}
export function buildSignGuardError(_isa: string) { return "preuves de build périmées (exit 144)"; }
export function exportCarry(_isa: string, _steps: Record<string, unknown>) { return false; }
TS
rc=0
out=$(LIFEOS_CARRY_TS="$tmp/FullRunCarryRefuse.ts" HOME="$tmp/home" bun "$root/opencode/sign-completeness-pre.mjs" --isa "$ISA" 2>&1) || rc=$?
[ "$rc" -ne 0 ] || fail "refus devrait échouer"
echo "$out" | grep -q 'preuves de build périmées' || fail "message exact refus: $out"
if echo "$out" | grep -q "clé d'empreinte ISA absente"; then fail "message mensonger clé absente: $out"; fi
ok "refus exportCarry → message garde build exact"

# 7) Wiring : l'étape vera garantit l'étape 1 avant de signer l'étape 2.
wf="$root/.github/workflows/_agent-run.yml"
grep -F -q 'ensure-completeness-pre.sh' "$wf" || fail "_agent-run sans ensure-completeness-pre.sh"
grep -F -q 'CheckCompleteness.ts' "$wf" || fail "_agent-run sans CheckCompleteness.ts"
grep -F -q 'sign-completeness-pre.mjs' "$root/opencode/ensure-completeness-pre.sh" \
  || fail "ensure-completeness-pre sans sign-completeness-pre.mjs"
grep -F -q 'déjà ancrée' "$root/opencode/sign-completeness-pre.mjs" \
  || fail "sign-completeness-pre sans garde d'idempotence"
grep -F -q 'PLAN_IDS' "$root/opencode/sign-completeness-pre.mjs" \
  || fail "sign-completeness-pre sans filtre PLAN_IDS (régression défaut 1)"
ok "wiring _agent-run → ensure-completeness-pre → sign-completeness-pre"

echo "PASS ensure-completeness-pre-test"
