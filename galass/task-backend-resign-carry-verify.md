# Re-signer fullrun-carry.json (étapes 1–4) au HEAD courant — Galass_backend lot

## Contexte
Sur `Galass_backend@integration/ms-lot-20261129`, l'ISA `MEMORY/WORK/2026-11-22-galass-lot-client/ISA.md` a 61/61 ISC cochés. Après le commit WIP `158df72d0` et le commit de nettoyage `3a35be10c`, le préflight `verify` renvoie `code=2/3` (`claims hors périmètre gelé : 1`) car `fullrun-carry.json` est encore signé sur l'ancien HEAD `8b7752bf6`.

## Action unique
1. Ne touche pas au code ni à `ISA.md` (ne décoche et ne réécris aucun ISC).
2. Re-signe uniquement `MEMORY/WORK/2026-11-22-galass-lot-client/fullrun-carry.json` (étapes 1 à 4) au périmètre / HEAD courant avec les outils LifeOS disponibles sur le runner (comme fait dans le commit `8b7752bf6`).
3. Vérifie avec le script de préflight (`start_step=verify`) qu'il passe sans code 2/3 (`claims hors périmètre gelé : 0`).
4. Commite uniquement `fullrun-carry.json` avec le message : `wip(carry): re-signer étapes 1-4 au HEAD 3a35be10c (verify) — backend lot`
5. Écris `/tmp/task_done.md` avec le résultat du préflight et le SHA du commit.