# Signer fullrun-carry.json (étapes 1–4) pour ouvrir la porte verify — Galass_Rider multistop

## Contexte
Sur `Galass_Rider`, l'ISA `MEMORY/WORK/20261006-galass-rider-multistop/ISA.md` a déjà **46/46 ISC cochés** (`open=0`), mais le préflight `start_step=verify` renvoie `code=2/3` (`porte completeness_pre`) car `fullrun-carry.json` pour les étapes 1–4 n'est pas encore présent/signé au HEAD courant.

## Actions exactes (NE PAS toucher au code applicatif)
1. Ne modifie aucun fichier Dart/Flutter/test.
2. Vérifie `MEMORY/WORK/20261006-galass-rider-multistop/ISA.md` (46/46 cochés). Si des coches sont périmées vis-à-vis de la garde du build, re-tamponne-les proprement via `ISATool.ts` avec la clé `ISA_STAMP_KEY` du runner sans perdre aucune preuve.
3. Crée/signe `MEMORY/WORK/20261006-galass-rider-multistop/fullrun-carry.json` pour les étapes 1 à 4 au HEAD courant avec les outils LifeOS du runner.
4. Lance le préflight en mode `start_step=verify` sur `MEMORY/WORK/20261006-galass-rider-multistop/ISA.md` et vérifie qu'il passe (pas de code 2/3).
5. Commite uniquement `MEMORY/WORK/20261006-galass-rider-multistop/` avec le message : `wip(carry): signer étapes 1-4 au HEAD courant (verify) — rider multistop`
6. Écris `/tmp/task_done.md` avec la sortie du préflight et le SHA du commit.