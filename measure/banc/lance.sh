#!/usr/bin/env bash
# Banc complet : environnement du projet pour le modèle actuel, environnement séparé pour les briques ouvertes.
set -euo pipefail
ici=$(cd "$(dirname "$0")" && pwd); export CIBLE=$PWD BANC_TMP=/tmp/wd MESURE_LIMIT=${1:-0}
[ "${3:-}" = liste ] && export LISTE=1
sudo mkdir -p /mnt/wd && sudo chown "$(id -un)" /mnt/wd && ln -sfn /mnt/wd /tmp/wd
echo decoupe > /tmp/etape
(cd api && uv sync -q && OMP_NUM_THREADS=1 PYTHONPATH="$ici" .venv/bin/python "$ici/decoupe.py")
echo installation > /tmp/etape
uv venv -q -p 3.12 /tmp/v; P=/tmp/v/bin/python
pi() { VIRTUAL_ENV=/tmp/v uv pip install -q "$@"; }
pi "numpy<2.2" "scikit-learn<1.8" joblib tensorflow-cpu==2.18.0 tensorflow-hub "setuptools<81"
pi torch==2.8.0 torchaudio==2.8.0 torchvision==0.23.0 --index-url https://download.pytorch.org/whl/cpu
pi "transformers<5" speechbrain panns_inference librosa pandas av huggingface_hub
git clone -q --depth 1 https://github.com/fschmid56/EfficientAT /tmp/EfficientAT
export PANNS=/tmp/cnn14.pth OMP_NUM_THREADS=1 PYTHONPATH="$ici" HF_HUB_DISABLE_TELEMETRY=1
( curl -sSfL --retry 3 --max-time 5400 -o "$PANNS.part" "https://zenodo.org/records/3987831/files/Cnn14_mAP%3D0.431.pth?download=1" && mv "$PANNS.part" "$PANNS" ) & dl=$!
etape() { echo "$*" > /tmp/etape; }
ko=""
lim=$([ "$MESURE_LIMIT" = 0 ] && echo 150m || echo 8m)
briques=${2:-yamnet,mn10,ast,clap,ecapa,whisper,panns}
for m in ${briques//,/ }; do
  if [ $m = panns ]; then etape attente poids panns; [ "$MESURE_LIMIT" = 0 ] || kill $dl 2>/dev/null || true; wait $dl || true; fi
  etape chrono $m
  { timeout $lim $P -W ignore "$ici/modeles.py" $m chrono && etape calcul $m && timeout $lim $P -W ignore "$ici/modeles.py" $m; } || { ko="$ko $m"; rm -rf "/tmp/wd/emb/$m"; }
  # première évaluation dès la première brique : une erreur d'évaluation se voit tôt
  if [ -z "${LISTE:-}" ] && [ "$MESURE_LIMIT" = 0 ] && [ $m = yamnet ]; then etape evaluation precoce; $P -W ignore "$ici/evalue.py"; fi
done
echo "en échec :$ko"
if [ "$MESURE_LIMIT" != 0 ]; then
  KO="$ko" $P - <<'PY'
import json, os, glob
json.dump({"essai": True, "briques_en_echec": os.environ["KO"].split(), "calage": json.load(open("/tmp/wd/calage.json")),
           "extraits": {os.path.basename(d): len(os.listdir(d)) for d in glob.glob("/tmp/wd/emb/*")},
           "modeles": {os.path.basename(f)[5:-5]: json.load(open(f)) for f in glob.glob("/tmp/wd/info-*.json")}}, open(os.environ["RESULT_DIR"] + "/essai.json", "w"), ensure_ascii=False, indent=1)
PY
  exit 0
fi
etape evaluation
if [ -n "${LISTE:-}" ]; then [ -z "$ko" ] || { echo "brique manquante"; exit 1; }; fi
$P -W ignore "$ici/evalue.py"
[ -z "${LISTE:-}" ] || exit 0
KO="$ko" $P - <<'PY'
import json, os
p = os.environ["RESULT_DIR"] + "/banc.json"; d = json.load(open(p)); d["briques_en_echec"] = os.environ["KO"].split(); json.dump(d, open(p, "w"), ensure_ascii=False, indent=1)
PY
git diff --quiet HEAD
