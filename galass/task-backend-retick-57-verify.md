# Re-cocher les 57 claims périmées + re-signer fullrun-carry.json — Galass_backend lot

## Contexte
Sur `Galass_backend@integration/ms-lot-20261129`, l'ISA `MEMORY/WORK/2026-11-22-galass-lot-client/ISA.md` a 61/61 ISC cochés, mais les commits `158df72d0` (image temporaire PHPUnit) et `3a35be10c` (sa suppression) ont rendu 57 coches périmées vis-à-vis de la garde du build (`preflight` renvoie `code=2/3`, `57 coche(s) périmée(s)`).

## Actions exactes (NE PAS toucher au code applicatif)
1. Ne modifie aucun fichier de code applicatif (`core/`, `app/`, `tests/`, etc.).
2. Utilise `ISATool.ts` (avec la clé `ISA_STAMP_KEY` du runner) pour re-tamponner / re-cocher proprement les claims périmées de `MEMORY/WORK/2026-11-22-galass-lot-client/ISA.md` au SHA courant (sans perdre aucune preuve existante).
3. Re-signe `MEMORY/WORK/2026-11-22-galass-lot-client/fullrun-carry.json` (étapes 1–4) au SHA courant.
4. Lance le script de préflight en mode `start_step=verify` sur `MEMORY/WORK/2026-11-22-galass-lot-client/ISA.md` et vérifie qu'il passe (0 claim périmée, 0 claim hors périmètre, pas de code 2/3).
5. Commite uniquement `ISA.md` et `fullrun-carry.json` avec le message : `chore(isa): re-tamponner 57 claims périmées + re-signer carry (verify) — backend lot`
6. Écris `/tmp/task_done.md` avec la sortie exacte du préflight et le SHA du commit.