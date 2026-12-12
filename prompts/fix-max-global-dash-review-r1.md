# Revue R1 — Max global preflight_feature fail-closed (PR #99)

Lecture seule. Aucun commit/push. Dépôt `LordThiouk/lifeos-ci`, branche `cursor/fix-max-global-dash-f30c`.

## Mission

Auditer que `preflight_feature` (Max global : `feature=""` + union F…) ne peut PAS masquer :
- ISC ouverte / non prouvée / invalidée dans une autre feature (ex. F3 hors union)
- ANTI-* ouverte
- `[scope:human]` ouverte ou cochée sans `[human-sig:…]` valide

Vérifier `max-global-preflight-gate.sh` + branchement `_agent-run.yml` (uniquement si `IN_FEATURE` vide et `PREFLIGHT_FEATURE` non vide).

## Livrable

Sur stdout, markdown avec :
- `VERDICT: CODE OK` ou `VERDICT: BLOQUANT` ou `VERDICT: OK AVEC RÉSIDUS`
- Fichier:ligne des preuves
- Bloquants (s'il y en a) et résidus mineurs
- Finir par une ligne JSON seule : `{"status":"pass"}` si pas de bloquant, sinon `{"status":"fail"}`
