# K3 (Driver lot) — build no-op + resignature des preuves + signature carry étape 4 (débloquer verify)

Dépôt `Galass_Driver`, branche **`integration/driver-ms-lot-20261129`**.
ISA : `MEMORY/WORK/2026-11-22-galass-driver-lot-client/ISA.md`.

## Diagnostic (déjà établi, ne pas réinterpréter)
Le préflight FullRun (`FullRunPreflight.ts --start-step verify --chain-phase verify`) refuse d'ouvrir `start_step=verify` : `claims hors périmètre gelé : 1` et `garde du build : 0 sans [@sha], 26 périmée(s)`. Un build-noop précédent a déjà re-signé l'étape 4 du carry (`fullrun-carry.json`, HEAD inchangé, `steps["4"].sha` mis à jour), mais cela ne suffit pas : la porte "garde du build" vérifie séparément que les preuves/evidences des claims de l'ISA portent un `[@sha]` récent et non périmé. Ce run-ci doit re-ancrer ces preuves, pas seulement re-signer le carry.

## Scope strict — AUCUN code applicatif, AUCUNE coche/décoche ISC
1. Confirmer d'abord `ISATool.ts verify` sur l'ISA Driver lot → noter le `progress` actuel.
2. `bun .claude/LIFEOS/TOOLS/FullRunPreflight.ts --isa MEMORY/WORK/2026-11-22-galass-driver-lot-client/ISA.md --start-step build --chain-phase build --details` : si `codes` non vide, corriger d'abord ce qui bloque l'étape build (sans toucher au code lib/).
3. `bun .claude/LIFEOS/TOOLS/FullRunPreflight.ts --isa MEMORY/WORK/2026-11-22-galass-driver-lot-client/ISA.md --start-step verify --chain-phase verify --details` : identifier précisément la ou les claims avec preuve périmée (sans `[@sha]` récent) citées dans le message "garde du build".
4. Pour chaque claim périmée identifiée : via `ISATool.ts` uniquement (jamais d'édition à la main), re-ancre la preuve existante sur le HEAD actuel de la branche (ajoute `[@sha]` avec le SHA courant à la ligne de preuve concernée, sans changer le fond de la preuve ni le statut coché/décoché de la claim). N'invente aucune preuve : si une preuve n'a plus de fondement réel, STOP et rapporte au lieu de la re-ancrer artificiellement.
5. `flutter test` (suite complète) pour confirmer l'absence de régression sur l'état actuel. **N'exécute PAS** `flutter build`/`flutter run`/`gradle`/`assembleDebug` (interdit par la politique de build).
6. Si vert : `HEAD=$(git rev-parse HEAD)`, re-signer l'étape 4 du carry (`FullRunCarry.exportCarry` ou équivalent officiel) ancrée sur `$HEAD`. Commit `wip(carry): build PASS — re-ancrage preuves + carry signé étape 4 (HEAD $HEAD) — driver lot`. **git push** sur la branche d'intégration, jamais sur main.
7. **Vérification obligatoire** : relance `bun .claude/LIFEOS/TOOLS/FullRunPreflight.ts --isa MEMORY/WORK/2026-11-22-galass-driver-lot-client/ISA.md --start-step verify --chain-phase verify --details` → doit afficher `codes: aucun`. Si ce n'est toujours pas le cas, rapporte l'erreur exacte, n'invente rien.

## Anti
Pas de code applicatif touché (lib/ en lecture seule). Pas de coche/décoche ISC. Pas de secret affiché. Pas de main/merge/force/reset/revert. Timeout/quota → STOP, écris ce qui est fait et ce qui manque.

## Après
`/tmp/task_done.md` : 1re ligne `{"status":"pass"}` ou `{"status":"fail"}`. Puis : résultat `flutter test`, SHA avant/après, liste des claims re-ancrées, sortie exacte du préflight verify final (codes), PROUVÉ vs INTERPRÉTÉ.
