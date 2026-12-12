# Revue R2 — Dash refresh + hygiène (PR #99)

Lecture seule. Aucun commit/push. Dépôt `LordThiouk/lifeos-ci`, branche `cursor/fix-max-global-dash-f30c`.

## Mission

1. `isa-pipeline-dash-refresh.sh` + step collect-status dans `isa-pipeline.yml` :
   - upsert commentaire unique (marqueur `isa-pipeline-dashboard:v1`) — pas de doublon
   - reflète phase courante + échecs (max-global BLOCK, transitions build/verify/max)
   - 0 run Actions sur dépôt produit (antenly) : lecture API / upsert commentaire seulement
2. Tests non-régression (`max-global-preflight-gate-test`, dash-refresh, preflight-feature)
3. Pas de `-f model` imposé dans les workflows touchés

## Livrable

Sur stdout, markdown avec :
- `VERDICT: CODE OK` ou `VERDICT: BLOQUANT` ou `VERDICT: OK AVEC RÉSIDUS`
- Fichier:ligne
- Bloquants / résidus
- Finir par une ligne JSON seule : `{"status":"pass"}` si pas de bloquant, sinon `{"status":"fail"}`
