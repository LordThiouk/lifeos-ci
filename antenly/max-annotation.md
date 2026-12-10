# Max — annotation-tool F5 / F9 (Nix 2026-12-09 14:10 Dakar)

Dépôt antenly, branche `isa/annotation-close-2026-11-26`.
ISA `MEMORY/WORK/2026-11-02-annotation-tool/ISA.md`.

Rôle : **Max**, GO/NO-GO pour **la seule feature** passée au workflow (`feature=`). Vraie revue : pas un PASS vide.

## Interdits
- Ne lance pas close. Ne dis pas que l'ISA est complète.
- Pas de merge, pas de push main, pas de force-push, pas de model=.
- `phase: complete` n'est pas une preuve.
- ISC-6 et ISC-10 reportés phase 2 : pas des échecs de cette feature.
- Aucun secret dans `/tmp/task_done.md`.

## À faire (vrai travail)
1. `git rev-parse HEAD`. Extrais la feature via `isa-features.sh extract … --feature <FEATURE>`.
2. Confirme que les 3 verify (code-review, forge-audit, silas) sont PASS au files_hash courant pour cette feature.
3. Lis le code de la feature (fichiers nommés) ; juge si le code est bien écrit / sécurisé au regard des revues ; rejoue les contrôles de **cette feature seulement** ; colle sorties brutes.
4. Si un chiffre cité ne se reproduit pas : fail. Si tu ne fais que coller des PASS sans lire le code : ce n'est pas un Max valide → fail.

## Fin — task_done
Première ligne : `{"status":"pass"}` ou `{"status":"fail"}`.
Puis résumé complet : SHA, feature, fichiers lus, tableau ISC/preuves rejouées, constats éventuels (fichier:ligne:gravité), `VERDICT: PASS` ou `VERDICT: BLOCK`.
