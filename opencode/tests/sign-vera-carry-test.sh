#!/usr/bin/env bash
# Tests unitaires sign-vera-carry.mjs (mock FullRunCarry, 0 lifeos, 0 réseau).
set -euo pipefail
here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
root=$(cd "$here/../.." && pwd)
script="$root/opencode/sign-vera-carry.mjs"

fail() { echo "FAIL: $*" >&2; exit 1; }
ok() { echo "ok: $*"; }

command -v bun >/dev/null 2>&1 || fail "bun requis"
[ -f "$script" ] || fail "script absent : $script"

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

# Mock FullRunCarry : empreinte fixe + store en mémoire fichier.
cat > "$tmp/FullRunCarry.ts" <<'TS'
import { readFileSync, writeFileSync, existsSync } from "node:fs";
import { dirname, join } from "node:path";

const STORE = process.env.MOCK_CARRY_STORE!;
const FP = process.env.MOCK_FP || "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa";
const SHA = process.env.MOCK_SHA || "bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb";

export function fingerprintOfIsaFile(_isa: string) {
  return process.env.MOCK_FP_EMPTY === "1" ? "" : FP;
}
export function repoHead(_isa: string) {
  return process.env.MOCK_SHA_NULL === "1" ? null : SHA;
}
export function readAllSignedSteps(_isa: string) {
  if (!existsSync(STORE)) return null;
  return JSON.parse(readFileSync(STORE, "utf8"));
}
export function exportCarry(isa: string, steps: Record<string, unknown>) {
  if (process.env.MOCK_EXPORT_FAIL === "1") return false;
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
  // Touche aussi un faux carry à côté de l'ISA pour simuler dirty git côté workflow.
  const carry = join(dirname(isa), "fullrun-carry.json");
  writeFileSync(carry, JSON.stringify({ payload: { steps: out }, sig: "mock" }));
  return true;
}
TS

mkdir -p "$tmp/work"
printf '# ISA\n- [ ] **ISC-1** — x\n' > "$tmp/work/ISA.md"
export LIFEOS_CARRY_TS="$tmp/FullRunCarry.ts"
export MOCK_CARRY_STORE="$tmp/steps.json"
export MOCK_FP="cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc"
export MOCK_SHA="dddddddddddddddddddddddddddddddddddddddd"

# 1) Étape 2 absente → écrit
rm -f "$MOCK_CARRY_STORE"
out=$(bun "$script" --isa "$tmp/work/ISA.md")
echo "$out" | grep -q '"ok":true' || fail "absent: $out"
echo "$out" | grep -q '"wrote":true' || fail "absent wrote: $out"
echo "$out" | grep -q '"step":2' || fail "absent step: $out"
ok "étape 2 absente → wrote"

# 2) Déjà ancré → no-op
out=$(bun "$script" --isa "$tmp/work/ISA.md")
echo "$out" | grep -q '"ok":true' || fail "déjà: $out"
echo "$out" | grep -q '"wrote":false' || fail "déjà wrote false: $out"
echo "$out" | grep -q 'déjà ancré' || fail "déjà reason: $out"
ok "étape 2 déjà ancrée → no-op"

# 3) scope_fp périmé → rewrite
python3 - <<'PY'
import json, os
store = os.environ["MOCK_CARRY_STORE"]
data = {
  "1": {"status": "pass", "at": "2026-12-01T00:00:00Z", "fp": "old", "scope_fp": "old", "sha": "oldsha"},
  "2": {"status": "skipped", "at": "2026-12-01T00:00:00Z", "fp": "oldfpoldfpoldfpoldfpoldfpoldfpoldfpoldfpoldfpoldfpoldfpoldf", "scope_fp": "oldfpoldfpoldfpoldfpoldfpoldfpoldfpoldfpoldfpoldfpoldfpoldf", "sha": "oldsha"},
}
open(store, "w").write(json.dumps(data))
PY
out=$(bun "$script" --isa "$tmp/work/ISA.md")
echo "$out" | grep -q '"ok":true' || fail "stale: $out"
echo "$out" | grep -q '"wrote":true' || fail "stale wrote: $out"
echo "$out" | grep -q 'périmé' || fail "stale reason: $out"
# step1 conservée
python3 - <<'PY'
import json, os
d = json.load(open(os.environ["MOCK_CARRY_STORE"]))
assert "1" in d and d["1"]["status"] == "pass", d
assert d["2"]["status"] == "pass"
assert d["2"]["scope_fp"] == os.environ["MOCK_FP"]
print("merge ok")
PY
ok "scope_fp périmé → rewrite + merge step1"

# 3b) Étapes 4–7 présentes (build signé) → ignorées (pas de buildSignGuardError)
python3 - <<'PY'
import json, os
store = os.environ["MOCK_CARRY_STORE"]
data = {
  "1": {"status": "skipped", "at": "2026-12-01T00:00:00Z", "fp": "old", "scope_fp": "old", "sha": "oldsha"},
  "2": {"status": "skipped", "at": "2026-12-01T00:00:00Z", "fp": "oldfpoldfpoldfpoldfpoldfpoldfpoldfpoldfpoldfpoldfpoldfpoldf", "scope_fp": "oldfpoldfpoldfpoldfpoldfpoldfpoldfpoldfpoldfpoldfpoldfpoldf", "sha": "oldsha"},
  "3": {"status": "pass", "at": "2026-12-01T00:00:00Z", "fp": "old", "scope_fp": "old", "sha": "oldsha"},
  "4": {"status": "pass", "at": "2026-12-01T00:00:00Z", "fp": "old", "scope_fp": "old", "sha": "oldsha"},
  "5": {"status": "pass", "at": "2026-12-01T00:00:00Z", "fp": "old", "scope_fp": "old", "sha": "oldsha"},
}
open(store, "w").write(json.dumps(data))
PY
# Mock qui échouerait si step 4 était ré-assertée (simule buildSignGuardError)
cat > "$tmp/FullRunCarryGuard.ts" <<'TS'
import { readFileSync, writeFileSync, existsSync } from "node:fs";
import { dirname, join } from "node:path";
const STORE = process.env.MOCK_CARRY_STORE!;
const FP = process.env.MOCK_FP || "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa";
const SHA = process.env.MOCK_SHA || "bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb";
export function fingerprintOfIsaFile(_isa: string) {
  return process.env.MOCK_FP_EMPTY === "1" ? "" : FP;
}
export function repoHead(_isa: string) {
  return process.env.MOCK_SHA_NULL === "1" ? null : SHA;
}
export function readAllSignedSteps(_isa: string) {
  if (!existsSync(STORE)) return null;
  return JSON.parse(readFileSync(STORE, "utf8"));
}
export function exportCarry(isa: string, steps: Record<string, unknown>) {
  if (steps["4"]) {
    // Simule le refus FullRunCarry.buildSignGuardError quand step 4 est ré-assertée.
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
  const carry = join(dirname(isa), "fullrun-carry.json");
  writeFileSync(carry, JSON.stringify({ payload: { steps: out }, sig: "mock" }));
  return true;
}
TS
out=$(LIFEOS_CARRY_TS="$tmp/FullRunCarryGuard.ts" bun "$script" --isa "$tmp/work/ISA.md")
echo "$out" | grep -q '"ok":true' || fail "drop4: $out"
echo "$out" | grep -q '"wrote":true' || fail "drop4 wrote: $out"
python3 - <<'PY'
import json, os
d = json.load(open(os.environ["MOCK_CARRY_STORE"]))
assert "4" not in d and "5" not in d, d
assert d["2"]["status"] == "pass" and d["2"]["scope_fp"] == os.environ["MOCK_FP"]
assert "3" in d and d["3"]["status"] == "pass"
print("plan-only ok")
PY
ok "étapes 4–7 droppées ; rewrite step2 OK malgré garde build"

# 3c) Serena : step 2 déjà à jour + step 3 vieux scope_fp → rewrite step 3 ; 4–7 ignorées
python3 - <<'PY'
import json, os
fp = os.environ["MOCK_FP"]
sha = os.environ["MOCK_SHA"]
store = os.environ["MOCK_CARRY_STORE"]
data = {
  "1": {"status": "skipped", "at": "2026-12-01T00:00:00Z", "fp": fp, "scope_fp": fp, "sha": sha},
  "2": {"status": "pass", "at": "2026-12-13T16:59:00Z", "fp": fp, "scope_fp": fp, "sha": sha},
  "3": {"status": "pass", "at": "2026-12-08T23:01:30Z", "fp": "393cf9d1oldfpoldfpoldfpoldfpoldfpoldfpoldfpoldfpoldfpoldf", "scope_fp": "393cf9d1oldfpoldfpoldfpoldfpoldfpoldfpoldfpoldfpoldfpoldf", "sha": "oldserenasha"},
  "4": {"status": "pass", "at": "2026-12-01T00:00:00Z", "fp": "old", "scope_fp": "old", "sha": "oldsha"},
  "5": {"status": "pass", "at": "2026-12-01T00:00:00Z", "fp": "old", "scope_fp": "old", "sha": "oldsha"},
}
open(store, "w").write(json.dumps(data))
PY
out=$(LIFEOS_CARRY_TS="$tmp/FullRunCarryGuard.ts" bun "$script" --isa "$tmp/work/ISA.md" --step 3)
echo "$out" | grep -q '"ok":true' || fail "step3: $out"
echo "$out" | grep -q '"wrote":true' || fail "step3 wrote: $out"
echo "$out" | grep -q '"step":3' || fail "step3 id: $out"
echo "$out" | grep -q 'étape 3 réécrite' || fail "step3 reason: $out"
python3 - <<'PY'
import json, os
d = json.load(open(os.environ["MOCK_CARRY_STORE"]))
fp = os.environ["MOCK_FP"]
sha = os.environ["MOCK_SHA"]
assert "4" not in d and "5" not in d, d
assert d["2"]["status"] == "pass" and d["2"]["scope_fp"] == fp, d["2"]
assert d["2"]["sha"] == sha, d["2"]
assert d["3"]["status"] == "pass" and d["3"]["scope_fp"] == fp, d["3"]
assert d["3"]["sha"] == sha, d["3"]
print("serena step3 rewrite ok")
PY
ok "step 2 à jour + step 3 périmé → rewrite 3 ; 4–7 droppées"

# 3d) --step 3 déjà ancré → no-op
out=$(LIFEOS_CARRY_TS="$tmp/FullRunCarryGuard.ts" bun "$script" --isa "$tmp/work/ISA.md" --step 3)
echo "$out" | grep -q '"ok":true' || fail "step3 déjà: $out"
echo "$out" | grep -q '"wrote":false' || fail "step3 déjà wrote: $out"
echo "$out" | grep -q 'déjà ancré' || fail "step3 déjà reason: $out"
ok "étape 3 déjà ancrée → no-op"

# 3e) --step hors plan (4) refusé
rc=0
out=$(bun "$script" --isa "$tmp/work/ISA.md" --step 4 2>&1) || rc=$?
[ "$rc" -eq 64 ] || fail "step4 rc=$rc $out"
echo "$out" | grep -q '2 (vera) ou 3 (serena)' || fail "step4 msg: $out"
ok "--step 4 refusé (plan-only)"

# 4) ISA sans critère
out=$(MOCK_FP_EMPTY=1 bun "$script" --isa "$tmp/work/ISA.md" || true)
echo "$out" | grep -q '"ok":false' || fail "empty fp: $out"
ok "ISA sans critère → fail"

# 5) Wiring _agent-run + fr-plan-vera + fr-plan-serena
wf="$root/.github/workflows/_agent-run.yml"
vera="$root/.github/workflows/fr-plan-vera.yml"
serena="$root/.github/workflows/fr-plan-serena.yml"
rg -q 'sign_vera_carry_step' "$wf" || fail "_agent-run sans sign_vera_carry_step"
rg -q 'sign-vera-carry.mjs' "$wf" || fail "_agent-run sans sign-vera-carry.mjs"
rg -q 'sign_vera_carry:' "$wf" || fail "_agent-run sans input sign_vera_carry"
rg -q 'sign_vera_carry: true' "$vera" || fail "fr-plan-vera sans sign_vera_carry: true"
rg -q 'sign_vera_carry: true' "$serena" || fail "fr-plan-serena sans sign_vera_carry: true"
rg -q 'SIGN_VERA_CARRY' "$wf" || fail "_agent-run sans env SIGN_VERA_CARRY"
rg -F -q 'serena) plan_step=3' "$wf" || fail "_agent-run sans mapping serena→étape 3"
rg -F -q -- '--step "$plan_step"' "$wf" || fail "_agent-run sans --step plan"
ok "wiring workflows"

echo "PASS sign-vera-carry-test"
