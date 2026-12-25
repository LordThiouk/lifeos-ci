#!/usr/bin/env bash
# Audit chiffré d'une variante : filtre, ina ou repli. Environnement du projet seulement.
set -euo pipefail
[ -z "${2:-}" ] || export ANCIEN=$2
ici=$(cd "$(dirname "$0")" && pwd); export CIBLE=$PWD OMP_NUM_THREADS=1 OPENBLAS_NUM_THREADS=1 TF_NUM_INTRAOP_THREADS=1 TF_NUM_INTEROP_THREADS=1 TF_CPP_MIN_LOG_LEVEL=3
if [ "$1" = ina ]; then
  export UV_PYTHON=3.13  # h5py du verrou n'a pas de paquet prêt pour le Python par défaut du runner
  (cd api && uv sync -q --extra ina)
  api/.venv/bin/python -c "from inaSpeechSegmenter import Segmenter; Segmenter(vad_engine='smn', detect_gender=False)"  # poids chargés une fois
else (cd api && uv sync -q); fi
api/.venv/bin/python -W ignore "$ici/audit.py" "$1"
