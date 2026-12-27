#!/usr/bin/env bash
# Copie les fichiers téléchargés vers le dossier de transit privé.
set -euo pipefail
mkdir -p "$PRIVE_DIR/transit"
find "$CORPUS_DIR" -type f \( -name '*.html' -o -name '*.mp3' \) -not -path '*/.cache/*' -exec cp {} "$PRIVE_DIR/transit/" \;
test "$(ls "$PRIVE_DIR/transit" | wc -l)" -eq 3
