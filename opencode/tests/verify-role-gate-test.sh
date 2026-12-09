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

# 7. silas : négation « aucun … critique … non corrigé » ne bloque pas
cat > "$T/silas-neg.md" <<'EOF'
{"status":"pass"}
## Sécurité
- secrets: aucun en dur
- chemins: bornés
- entrées: validées
- dépendances: lockfile
- API: aucune surface nouvelle
**Sécurisé.** Aucun problème critique ou élevé non corrigé sur le périmètre.
Verdict sécurité : le code est sécurisé.
EOF
out=$(bash "$G" --role silas --task-done "$T/silas-neg.md" 2>&1); rc=$?
eq "$rc" "0" "7a silas négation → code 0"
eq "$out" "PASS" "7b silas négation → PASS"

# 8. silas : SÉCURISÉ en capitales (fold unicode) → PASS
cat > "$T/silas-caps.md" <<'EOF'
{"status":"pass"}
## Sécurité
- secrets: RAS
- chemins: ok
- entrées: ok
- dépendances: ok
- API: aucune
## Verdict
**SÉCURISÉ** — aucun problème critique ou élevé.
EOF
out=$(bash "$G" --role silas --task-done "$T/silas-caps.md" 2>&1); rc=$?
eq "$rc" "0" "8a silas SÉCURISÉ → code 0"
eq "$out" "PASS" "8b silas SÉCURISÉ → PASS"

# 9. code-review : libellé [Important] / [Minor] compte comme gravité
cat > "$T/cr-imp.md" <<'EOF'
{"status":"pass"}
## Code review
1. **[Important — 85]** Source dupliquée — `api/src/antenly_api/annotation/models.py:468`
2. **[Minor — 82]** dict mutable — `models.py:509`
Verdict : le code est bien écrit.
EOF
out=$(bash "$G" --role code-review --task-done "$T/cr-imp.md" 2>&1); rc=$?
eq "$rc" "0" "9a code-review Important/Minor → code 0"
eq "$out" "PASS" "9b code-review Important/Minor → PASS"

# 10. silas : finding critique réellement ouvert → BLOCK
cat > "$T/silas-open.md" <<'EOF'
{"status":"pass"}
## Sécurité
- secrets: RAS
- chemins: ok
- entrées: ok
- dépendances: ok
- API: ok
Finding critique non corrigé : injection SQL encore ouverte dans handlers.py:12.
Verdict sécurité : non sécurisé.
EOF
out=$(bash "$G" --role silas --task-done "$T/silas-open.md" 2>&1); rc=$?
eq "$rc" "1" "10 silas critique ouvert → code 1"

echo "résumé : $pass ok, $fail ko"
[ "$fail" -eq 0 ]
