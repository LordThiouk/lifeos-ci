# Task — push_branch : rescue + --rebase-merges (Papa GO 09:40)

Dépôt **`lifeos-ci`**. Branche **`cursor/rescue-merge-push-e410`** (créée depuis `fix/extra-repos-full` @ `6bbcba4`).

## Contexte
Dans `.github/workflows/_agent-run.yml`, `push_branch` (~L1132–1187) rebase sur `origin/<branche>` avant push. Si le rebase échoue → « push annulé » et le travail (merge + tests) disparaît avec le runner. Cas réels Driver : run `46241284748` (merge aplati) ; `46245098696` (conflit ISA, merge perdu). `--rebase-merges` seul ne suffit pas quand la remote a avancé sur le même fichier.

## Interdits
- Ne pas toucher `main` / `master` / branches lot/MS des apps Galass_*.
- Ne pas affaiblir `lifeos-guard.sh` destination (seul `main|master|HEAD` interdit ; `rescue/...` reste autorisé).
- Jamais de force-push.
- Ne pas annuler de runs en cours.
- **Aucun commit d’adoption** tant que les 3 cas de test ne sont pas verts. Si un cas rouge → **STOP** (pas de commit workflow) ; documenter dans `/tmp/task_done.md`.

## Correction demandée

### 1) Rescue si rebase échoue
Avant le rebase, mémoriser `h=$(rev-parse HEAD)`.
Si `rebase origin/<branche>` échoue :
1. `rebase --abort` (HEAD doit revenir à `h`).
2. Pousser ce HEAD (`h`) vers `rescue/<branche>-<sha7>` (`sha7` = 7 premiers chars de `h`) en passant par **les mêmes contrôles** que le push normal :
   - ancêtre du SHA de départ (`merge-base --is-ancestor "$base" "$h"`)
   - `lifeos-guard.sh destination` (branche = `rescue/...`)
   - gitleaks sur `$base..$h`
   - copie locale bare + cohérence SHA
   - `git push --no-verify` **sans** `--force`
3. Ensuite **échouer** le step avec un message qui nomme explicitement la branche de sauvetage et le SHA (ex. `rescue/... (abcdef1) poussée ; rebase en conflit, push principal annulé`).

### 2) `--rebase-merges` conditionnel
Quand la plage `origin/<branche>..HEAD` contient au moins un merge (`git rev-list --merges origin/<branche>..HEAD` non vide) → `git rebase --rebase-merges origin/<branche>`. Sinon → `git rebase origin/<branche>` (comportement linéaire **identique** à aujourd’hui).

### 3) Linéaire inchangé
Histoire sans merge + remote inchangée → même fast-forward push qu’avant.

## Implémentation (recommandée)
- Extraire la logique rebase/rescue dans un script testable, ex. `opencode/push-resync.sh`, appelé depuis `push_branch` dans `_agent-run.yml` (garder les contrôles auth/gitleaks/copie/push dans le yml ou dans le script — l’essentiel est qu’un test local file:// puisse exercer les 3 cas).
- Ne pas refactorer hors scope.

## TEST AVANT ADOPTION (obligatoire)
Dépôt **jetable** local (`file://` bare), **pas** Galass_* (noms type `sandbox-toy`). 3 cas ; coller les sorties dans `/tmp/task_done.md` :

**a)** Histoire linéaire, branche distante inchangée → push normal OK ; tip = HEAD agent.

**b)** Merge de l’agent (2 parents), branche distante inchangée → après resync/push, le tip a **encore 2 parents** (merge non aplati).

**c)** Merge de l’agent, branche distante avancée sur le **même fichier** → conflit rebase → branche `rescue/<branche>-<sha7>` poussée avec le merge **intact** (2 parents) ; le flux principal échoue avec le message qui nomme rescue+SHA.

Commande typique : `bash opencode/tests/push-resync-test.sh` (créer ce fichier).  
Si un cas échoue → **STOP**, pas de commit sur le workflow.

## Commit (après 3 verts seulement)
Un **seul** commit isolé sur `cursor/rescue-merge-push-e410`, message ex. :
`fix(agent-run): rescue branch on rebase conflict + --rebase-merges`

Inclure : script + test + câblage `_agent-run.yml`.

`/tmp/task_done.md` doit contenir :
- verdict des 3 cas (a/b/c) avec extraits de sortie
- SHA du commit
- `git show --stat <SHA>`
- note : adoption sur `fix/extra-repos-full` = hors scope de ce job (orchestrateur après verts)

## Hors scope
Rapports `reports/`, apps Rider/Driver, cancel de runs, cocher ISC.
