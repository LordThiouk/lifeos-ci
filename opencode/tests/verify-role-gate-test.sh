#!/usr/bin/env bash
# Tests de opencode/verify-role-gate.sh : refuse un PASS tests-only ; exige le rôle.
set -uo pipefail
HERE=$(cd "$(dirname "$0")" && pwd)
G="$HERE/../verify-role-gate.sh"
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
pass=0; fail=0
ok() { echo "ok $1"; pass=$((pass + 1)); }
ko() { echo "ko $1"; fail=$((fail + 1)); }
eq() { [ "$1" = "$2" ] && ok "$3" || ko "$3 (attendu [$2], obtenu [$1])"; }

# 1. tests-only → BLOCK pour code-review
cat > "$T/tests.md" <<'EOF'
{"status":"pass"}
pytest api/tests -q
37 passed
EOF
out=$(bash "$G" --role code-review --task-done "$T/tests.md" 2>&1); rc=$?
eq "$rc" "1" "1a tests-only code-review → code 1"
printf '%s' "$out" | grep -q '^BLOCK ' && ok "1b tests-only → BLOCK" || ko "1b [$out]"

# 2. code-review complet → PASS
cat > "$T/cr.md" <<'EOF'
{"status":"pass"}
## Code review
- fichier: src/foo.ts:12 gravité: low — naming ok après relecture
Verdict qualité : le code est bien écrit.
EOF
out=$(bash "$G" --role code-review --task-done "$T/cr.md" 2>&1); rc=$?
eq "$rc" "0" "2a code-review complet → code 0"
eq "$out" "PASS" "2b code-review → PASS"

# 3. silas sans section sécurité → BLOCK
cat > "$T/silas-bad.md" <<'EOF'
{"status":"pass"}
pytest ok 10 passed
EOF
out=$(bash "$G" --role silas --task-done "$T/silas-bad.md" 2>&1); rc=$?
eq "$rc" "1" "3a silas sans sécurité → code 1"

# 4. silas complet → PASS
cat > "$T/silas.md" <<'EOF'
{"status":"pass"}
## Sécurité
- secrets: aucun en dur
- chemins: paths.py borne les uploads
- entrées: validation Pydantic
- dépendances: lockfile présent
- API: auth token scopé
Verdict sécurité : le code est sécurisé.
EOF
out=$(bash "$G" --role silas --task-done "$T/silas.md" 2>&1); rc=$?
eq "$rc" "0" "4a silas complet → code 0"
eq "$out" "PASS" "4b silas → PASS"

# 5. forge-audit tests-only → BLOCK
out=$(bash "$G" --role forge-audit --task-done "$T/tests.md" 2>&1); rc=$?
eq "$rc" "1" "5 forge-audit tests-only → code 1"

# 6. forge-audit complet → PASS
cat > "$T/forge.md" <<'EOF'
{"status":"pass"}
## Forge audit
- ISC-1 preuve fichier: api/tests/x.py OK
- cases cochées alignées
Verdict : le code est bien écrit ; ISA honnête.
EOF
out=$(bash "$G" --role forge-audit --task-done "$T/forge.md" 2>&1); rc=$?
eq "$rc" "0" "6a forge → code 0"
eq "$out" "PASS" "6b forge → PASS"

echo "résumé : $pass ok, $fail ko"
[ "$fail" -eq 0 ]
