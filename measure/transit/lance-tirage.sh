#!/usr/bin/env bash
# Copie le tirage (JSON, aucun audio) vers le dossier de transit privé.
set -euo pipefail
mkdir -p "$PRIVE_DIR/transit"
find "$CORPUS_DIR" -type f -name 'tirage.json' -not -path '*/.cache/*' -exec cp {} "$PRIVE_DIR/transit/" \;
test "$(ls "$PRIVE_DIR/transit" | wc -l)" -eq 1
