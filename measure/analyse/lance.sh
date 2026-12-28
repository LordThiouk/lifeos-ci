#!/usr/bin/env bash
# Analyse d'une séance de sondage : chiffres agrégés seulement.
set -euo pipefail
ici=$(cd "$(dirname "$0")" && pwd)
export CIBLE=$PWD OMP_NUM_THREADS=1 OPENBLAS_NUM_THREADS=1 TF_NUM_INTRAOP_THREADS=1 TF_NUM_INTEROP_THREADS=1 TF_CPP_MIN_LOG_LEVEL=3
echo installation > /tmp/etape
(cd api && uv sync -q --extra ina)
(cd engine && cargo build -q --release --locked) && export ANTENLY_FP_BIN="$PWD/engine/target/release/antenly"
api/.venv/bin/python "$ici/analyse.py"
echo passages-courts > /tmp/etape
api/.venv/bin/python -W ignore "$ici/courts.py"
