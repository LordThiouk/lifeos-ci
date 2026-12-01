# Re-signature carry FullRun + vérif ISC-75 sur Galass_backend@integration/ms-lot-20261129

## Contexte
Le commit `1076336e` (`fix(driver): exposer offer_timeout serveur dans l'offre dashboard (ISC-81)`) vient d'être poussé sur `integration/ms-lot-20261129`. Du coup, le préflight FullRun de `MEMORY/WORK/2026-11-22-galass-lot-client/ISA.md` signale `1 claim hors périmètre gelé` et refuse d'ouvrir `start_step=verify`.
Par ailleurs, un audit Forge précédent a mentionné `ISC-75` relâché sans trace dans la section `Decisions`.

## Travail à faire (strictement borné, rapide — < 4 min)
1. Lance le préflight FullRun (`FullRunPipeline.ts` / `CheckCompleteness --json`) sur `MEMORY/WORK/2026-11-22-galass-lot-client/ISA.md` pour identifier la claim exacte hors périmètre gelé.
2. Vérifie `ISC-75` dans l'ISA : si une décision d'assouplissement manque dans `Decisions` ou si la preuve doit être alignée sans toucher au code, documente-la proprement via `ISATool.ts`.
3. Re-coche la ou les claims touchées (si nécessaire) et re-signe le carry FullRun (étapes 1-4) **uniquement** via `ISATool.ts` / outils officiels LifeOS (avec `ISA_STAMP_KEY` déjà dans l'env CI), puis vérifie que le préflight ouvre bien `start_step=verify` (0 claim hors périmètre gelé, 0 claim ouverte à cocher).
4. Vérifie `gitleaks` (0 secret), commite et pousse sur `integration/ms-lot-20261129` (jamais `main`).
5. Écris `/tmp/task_done.md` avec en 1re ligne exacte `{"status":"pass"}` (ou `{"status":"fail"}`), suivi du SHA poussé et de la sortie exacte du préflight.
