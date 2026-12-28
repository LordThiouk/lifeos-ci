#!/usr/bin/env bash
# Analyse d'une séance de sondage : chiffres agrégés seulement.
set -euo pipefail
ici=$(cd "$(dirname "$0")" && pwd)
export CIBLE=$PWD
(cd api && uv sync -q)
api/.venv/bin/python "$ici/analyse.py"
