#!/usr/bin/env bash
# Tirage, pré-annotation et prédictions du jeu test continu. Ne mesure rien.
set -euo pipefail
export OMP_NUM_THREADS=2 TF_CPP_MIN_LOG_LEVEL=3
echo installation > /tmp/etape
(cd api && uv sync -q --extra ina)
(cd engine && cargo build -q --release --locked) && export ANTENLY_FP_BIN="$PWD/engine/target/release/antenly"
api/.venv/bin/python -c "
from inaSpeechSegmenter import Segmenter; Segmenter(vad_engine='smn', detect_gender=False)
import sys; sys.path.insert(0, 'api/src')
from antenly_api.segmentation import yamnet; yamnet.model_directory()"  # poids chargés une fois
echo tirage > /tmp/etape
PYTHONPATH=api/src api/.venv/bin/python -W ignore scripts/corpus/tirage_continu.py \
  --corpus "$CORPUS_DIR" --out "$PRIVE_DIR" > "$PRIVE_DIR/resume.txt"
tail -n 1 "$PRIVE_DIR/resume.txt" > "$RESULT_DIR/tirage.json"
rm "$PRIVE_DIR/resume.txt"
