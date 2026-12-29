#!/usr/bin/env bash
# Comparaison avant / après : usage lance.sh <train|sondage> <part> <parts> <commit avant>
set -euo pipefail
ici=$(cd "$(dirname "$0")" && pwd)
export CIBLE=$PWD OMP_NUM_THREADS=1 OPENBLAS_NUM_THREADS=1 TF_NUM_INTRAOP_THREADS=1 TF_NUM_INTEROP_THREADS=1 TF_CPP_MIN_LOG_LEVEL=3
sudo mkdir -p /mnt/wd && sudo chown "$(id -un)" /mnt/wd && export BANC_TMP=/mnt/wd AVANT=/mnt/wd/avant
echo installation > /tmp/etape
git worktree add -q "$AVANT" "$4"
for r in "$CIBLE" "$AVANT"; do (cd "$r/api" && uv sync -q --extra ina); done
(cd engine && cargo build -q --release --locked) && export ANTENLY_FP_BIN="$PWD/engine/target/release/antenly"
api/.venv/bin/python -c "
from inaSpeechSegmenter import Segmenter; Segmenter(vad_engine='smn', detect_gender=False)
import sys; sys.path.insert(0, 'api/src')
from antenly_api.segmentation import yamnet; yamnet.model_directory()"
api/.venv/bin/python -W ignore "$ici/compare.py" "$1" "$2" "$3"
sudo rm -rf /mnt/wd || true
