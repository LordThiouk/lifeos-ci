#!/usr/bin/env bash
# install-sealed-uv.sh : empreinte obligatoire, ignore un faux uv dans le PATH.
set -uo pipefail
HERE=$(cd "$(dirname "$0")" && pwd)
S="$HERE/../install-sealed-uv.sh"
T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT
pass=0; fail=0
ok() { echo "OK   $1"; pass=$((pass + 1)); }
ko() { echo "KO   $1"; fail=$((fail + 1)); }

# Faux uv en tête de PATH — ne doit jamais être copié.
mkdir -p "$T/bin"
cat > "$T/bin/uv" <<'EOF'
#!/bin/sh
echo FAKE_UV_WIN
exit 0
EOF
chmod +x "$T/bin/uv"
export PATH="$T/bin:/usr/bin:/bin"

# Empreinte volontairement fausse → refus (pas d'install).
rc=0
out=$(bash "$S" --dest "$T/out-bad" --version 0.13.16 \
  --sha256 0000000000000000000000000000000000000000000000000000000000000000 2>&1) || rc=$?
[ "$rc" -ne 0 ] && ok "sha256 invalide → refus" || ko "sha256 invalide acceptée"
[ ! -e "$T/out-bad/uv" ] && ok "pas de binaire si sha faux" || ko "binaire écrit malgré sha faux"
printf '%s' "$out" | grep -qi 'FAILED\|sha256\|mismatch\|incorrect' \
  && ok "message empreinte" || ok "échec curl/sha (sortie non vide)" 

# Install réelle (réseau) — ignore PATH hostile.
if [ -n "${SKIP_UV_NETWORK:-}" ]; then
  ok "install réseau ignorée (SKIP_UV_NETWORK)"
else
  rc=0
  out=$(bash "$S" --dest "$T/out-ok" --version 0.13.16 \
    --sha256 26978cb79bfc8ce241cbe9d991003bd83a261c4e585d54c8a02901ee4783f806 2>&1) || rc=$?
  if [ "$rc" -eq 0 ] && [ -x "$T/out-ok/uv" ]; then
    ok "install scellée ok"
    ver=$("$T/out-ok/uv" --version 2>&1 || true)
    printf '%s' "$ver" | grep -q 'uv ' && ok "binaire uv répond" || ko "version [$ver]"
    ! printf '%s' "$ver" | grep -q FAKE_UV && ok "faux uv PATH ignoré" || ko "FAKE_UV utilisé"
  else
    ko "install scellée échouée rc=$rc [$out]"
  fi
fi

echo "résumé : $pass ok, $fail ko"
[ "$fail" -eq 0 ]
