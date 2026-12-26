#!/usr/bin/env bash
# Validation croisée stricte (fichier, station, jour), entraînement seul ; aucun modèle livré.
set -euo pipefail
ici=$(cd "$(dirname "$0")" && pwd)
export CIBLE=$PWD MESURE_LIMIT=${1:-0} OMP_NUM_THREADS=1 OPENBLAS_NUM_THREADS=1 TF_NUM_INTRAOP_THREADS=1 TF_NUM_INTEROP_THREADS=1 TF_CPP_MIN_LOG_LEVEL=3
sudo mkdir -p /mnt/wd && sudo chown "$(id -un)" /mnt/wd && export BANC_TMP=/mnt/wd
echo installation > /tmp/etape
(cd api && uv sync -q --extra ina)
(cd engine && cargo build -q --release --locked) && export ANTENLY_FP_BIN="$PWD/engine/target/release/antenly"
api/.venv/bin/python -c "
from inaSpeechSegmenter import Segmenter; Segmenter(vad_engine='smn', detect_gender=False)
import sys; sys.path.insert(0, 'api/src')
from antenly_api.segmentation import yamnet; yamnet.model_directory()"  # poids chargés une fois
api/.venv/bin/python -W ignore "$ici/stations.py"
sudo rm -rf /mnt/wd || true  # /mnt appartient à root : un nettoyage raté ne doit rien annuler
