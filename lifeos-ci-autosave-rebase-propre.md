# lifeos-ci — un rebase propre ne doit pas faire revenir du code retiré par l'agent (Papa, 2026-12-23)

Dépôt lifeos-ci (public), branche existante `fix/autosave-keep-agent-commits` (PR #129, brouillon), tête attendue `7352e67` ou un descendant. Continue sur cette branche. Correctif **générique** : aucun nom de produit, dossier métier ni identifiant de critère, ni dans le code, ni dans les tests, ni dans les messages.

## Le trou, reproduit
Dans `opencode/push-branch.sh`, le script tente d'abord un rebase sur le distant et accepte l'arbre rebasé s'il réussit. L'origine des commits distants n'est vérifiée qu'en cas de conflit. Or :
1. la sauvegarde automatique de ce run committe `wip.txt` et le pousse ;
2. l'agent fait `git reset --soft` vers la base, retire `wip.txt` et recommitte autre chose ;
3. le rebase réussit sans conflit, et `wip.txt` revient dans l'arbre poussé, sans avertissement.

## Règle voulue
1. Distant déjà ancêtre de HEAD : avance rapide, inchangé.
2. Sinon, décide de l'origine **avant** tout rebase. Si TOUS les commits présents seulement sur le distant sont des sauvegardes connues de ce run (SHA notés dans l'état du démon, jamais un message de commit), l'arbre final de l'agent fait foi, que le rebase puisse réussir ou non : pas de rebase, fusion `-s ours` déjà utilisée en cas de conflit, puis push en avance rapide.
3. Sinon (au moins un commit étranger présent seulement sur le distant) : rebase comme aujourd'hui. S'il réussit, on le garde ; s'il échoue, branche de secours comme aujourd'hui.
4. État du démon absent, vide ou illisible : l'origine n'est pas prouvée, donc traitement du point 3.
Jamais de force-push. Mêmes contrôles qu'avant sur tous les chemins : gitleaks, garde de destination, ancêtre du SHA de départ, clé ISA. L'arbre poussé au point 2 doit être identique à l'arbre de l'agent : vérifie-le dans le script avant le push et refuse sinon. Mets à jour les commentaires d'en-tête et la ligne de journal pour qu'ils disent la nouvelle règle.

## Tests, écrits d'abord, dans `opencode/tests/push-branch-test.sh`
- **Nouveau cas 9** : le scénario ci-dessus. Vérifie d'abord dans le test que le rebase serait propre (sur une copie), puis que l'arbre poussé est exactement celui de l'agent (`wip.txt` absent), que le commit de l'agent est présent sous son SHA d'origine, et que la sauvegarde reste un ancêtre du distant. Montre qu'il ÉCHOUE sur `7352e67` avant le correctif, et note la sortie.
- **Nouveau cas 10** : une sauvegarde de ce run ET un commit étranger sur un autre fichier, tous deux seulement sur le distant : le commit étranger est conservé.
- Les huit cas existants restent, sans être affaiblis ni réécrits pour passer, y compris le cas 2 (commit étranger sur un autre fichier conservé, sans fusion).
- Corrige les deux avertissements ShellCheck SC2337 de ce fichier de test, sans changer ce qu'il vérifie.

## Preuve
- `bash opencode/tests/push-branch-test.sh` : 10 cas verts.
- Suite complète `bash opencode/tests/run-all.sh` verte. Elle est longue : lance-la en arrière-plan vers `/tmp/run-all.log`, avec une lecture au moins toutes les 90 s (une commande muette 360 s te fait couper). Donne le nombre de tests passés et le code de sortie. Si un test échoue, relance-le aussi sur `7352e67` pour dire s'il échouait déjà ; ne le modifie pas.
- ShellCheck propre sur les fichiers touchés, actionlint si le workflow est touché (il ne devrait pas l'être).

## Limites
- Fichiers attendus : `opencode/push-branch.sh` et `opencode/tests/push-branch-test.sh`. Tout autre changement doit être justifié. Ne touche ni à `models.txt`, ni aux gardes, ni aux autres correctifs que tu croiserais : note-les.
- Pas de merge, pas de push (le harnais pousse), rien sur `main`, PR toujours en brouillon. Aucune branche supprimée.
- Ne réécris pas l'historique de cette branche (`reset`, `amend`, `rebase`, `stash`) : ajoute tes commits par-dessus les `wip(autosave)`. Dans les dépôts temporaires des tests, tu fais ce qu'il faut.
- Un vrai commit avec un message clair, auteur `Papa Diop <76528706+LordThiouk@users.noreply.github.com>`. Licences permissives, aucune nouvelle dépendance. Aucun secret dans les journaux.
- Dernier acte : `/tmp/task_done.md`, première ligne exactement `{"status":"pass"}` ou `{"status":"fail"}`, puis SHA, sortie du cas 9 avant et après, résultat de la suite complète.
