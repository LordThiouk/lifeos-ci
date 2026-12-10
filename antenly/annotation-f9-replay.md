# Antenly annotation — rejeu F9 / ISC-43 (Nix 2026-12-09 17:40 Dakar)

Branche `isa/annotation-close-2026-11-26`. Rôle **Forge**. F9 lane humaine.

## Contrôle machine
ISC-43 : `uv run pytest api/tests/annotation/test_manifest_hash.py -k thresholds`
Rejoue. Si PASS : documente ; coche seulement si ISATool tick --evidence est légitime pour une claim [scope:human] (sinon laisse [ ] et rapporte le vert du pytest).
ISC-47 : ne pas inventer d'acte Papa.

Pas freeze-750, pas max, pas verify, pas carry manuel.
Auteur : Papa Diop <76528706+LordThiouk@users.noreply.github.com>.

## /tmp/task_done.md
{"status":"pass"|"fail"} + résultats.
