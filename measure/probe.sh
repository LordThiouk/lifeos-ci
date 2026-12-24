#!/usr/bin/env bash
# probe.sh <nom> module|tests <arguments...>, lancé depuis la racine du dépôt cible.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
command -v strace >/dev/null || sudo apt-get install -y -qq strace >/dev/null 2>&1 || true
cd api && uv sync -q
[ -z "${CORPUS_DIR:-}" ] || export ANTENLY_CORPUS_AUDIO="$CORPUS_DIR"
.venv/bin/python "$here/probe.py" "$@"
git diff --quiet HEAD || { echo "le dépôt cible a changé pendant la mesure"; exit 1; }
