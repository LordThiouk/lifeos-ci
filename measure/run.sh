#!/usr/bin/env bash
# run.sh <script.py> <arguments...>, lancé depuis la racine du dépôt cible.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd); script=$1; shift
command -v strace >/dev/null || sudo apt-get install -y -qq strace >/dev/null 2>&1 || true
cd api && uv sync -q
[ -z "${CORPUS_DIR:-}" ] || export ANTENLY_CORPUS_AUDIO="$CORPUS_DIR"
.venv/bin/python "$here/$script" "$@"
git diff --quiet HEAD || { echo "le dépôt cible a changé pendant la mesure"; exit 1; }
