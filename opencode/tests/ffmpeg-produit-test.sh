#!/usr/bin/env bash
# Version de ffmpeg déclarée par le produit : détection et branchement.
set -euo pipefail
here=$(cd "$(dirname "$0")/.." && pwd)
s="$here/ffmpeg-produit.sh"
d=$(mktemp -d); trap 'rm -rf "$d"' EXIT
ko() { echo "FAIL $*"; exit 1; }
sha=$(printf 'a%.0s' {1..64})

[ -z "$(bash "$s" declared "$d")" ] || ko "dépôt sans Dockerfile : rien attendu"
printf 'FROM debian\n' > "$d/Dockerfile"
[ -z "$(bash "$s" declared "$d")" ] || ko "Dockerfile sans version : rien attendu"
printf 'ARG FFMPEG_VERSION=7.1.1\nARG FFMPEG_SHA256=%s\n' "$sha" > "$d/Dockerfile.ingest"
[ "$(bash "$s" declared "$d")" = "7.1.1 $sha" ] || ko "version déclarée non lue"
printf 'ARG FFMPEG_VERSION=8.0.1\nARG FFMPEG_SHA256=%s\n' "$sha" > "$d/Dockerfile.autre"
! bash "$s" declared "$d" >/dev/null 2>&1 || ko "versions contradictoires acceptées"
rm "$d/Dockerfile.autre"
printf 'ARG FFMPEG_VERSION=7.1.1\n' > "$d/Dockerfile.ingest"
! bash "$s" declared "$d" >/dev/null 2>&1 || ko "version sans SHA-256 acceptée"
printf 'ARG FFMPEG_VERSION=7.1;rm\nARG FFMPEG_SHA256=%s\n' "$sha" > "$d/Dockerfile.ingest"
! bash "$s" declared "$d" >/dev/null 2>&1 || ko "version invalide acceptée"

python3 - "$here/../.github/workflows/_agent-run.yml" <<'PY' || ko "branchement _agent-run.yml"
import sys, yaml
names = [s.get("name") for s in yaml.safe_load(open(sys.argv[1]))["jobs"]["run"]["steps"]]
order = ["Version de ffmpeg déclarée par le produit", "Compiler le ffmpeg déclaré",
         "Cache du ffmpeg déclaré (écriture)", "Installer ffmpeg", "Journal en direct (démon root, jeton hors d'opencode)"]
idx = [names.index(n) for n in order]
assert idx == sorted(idx), idx
PY
echo "PASS ffmpeg-produit"
