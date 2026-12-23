# lifeos-ci — la sauvegarde automatique ne doit plus faire perdre les commits d'un agent (Papa, 2026-12-23)

Dépôt lifeos-ci (public), branche `fix/autosave-keep-agent-commits`, créée depuis `main` (`9588c32`). Correctif **générique** : aucun nom de produit, de branche métier ni chemin métier en dur, ni dans le code ni dans les tests. PR en brouillon, jamais mergée par toi.

## Cause constatée
1. `opencode/wippush.sh` (démon) appelle `opencode/autosave.sh`, qui committe `wip(autosave)` ou `wip(carry)` sur la branche de travail, puis pousse cette branche.
2. L'agent réécrit ensuite son historique local (`git reset --soft`, `commit --amend`) : le commit déjà poussé n'est plus un ancêtre de HEAD.
3. À la fin, `push_branch` dans `.github/workflows/_agent-run.yml` fait `git rebase origin/<branche>`. Les deux côtés touchent les mêmes lignes : conflit, « push annulé », et le runner est effacé. Tous les commits de l'agent sont perdus alors que son travail était valide.

## Comportement attendu
- **Cas normal inchangé** : la branche distante est un ancêtre de HEAD, ou le rebase passe.
- **Conflit, et tous les commits présents seulement à distance viennent de la sauvegarde automatique de CE run** : garde les commits de l'agent et son arbre final exact, sans `--force`. Par exemple une fusion `-s ours` de la branche distante dans HEAD : l'historique sauvegardé reste visible et le push reste en avance rapide. La preuve d'origine vient des SHA notés par le démon dans son état (`WIP_STATE`), jamais du seul message de commit, qu'un agent peut imiter. Attention : un commit de l'agent poussé par le démon est aussi dans ce cas, l'arbre final de l'agent fait foi.
- **Tout autre conflit** (commit d'une autre personne ou d'un autre run à distance) : n'écrase rien. Pousse les commits de l'agent sur une branche de secours distincte et valide, contenant le nom du job et l'identifiant du run, puis termine le job en échec avec un message qui nomme cette branche.
- La branche de secours passe par les MÊMES contrôles que le push normal : gitleaks sur la plage complète, garde de destination, `main`/`master` interdits, ancêtre du SHA de départ, contrôle de clé ISA. Un contrôle en échec bloque aussi le secours.
- Jamais de force-push. Aucun secret, jeton, contenu ni nom de fichier dans les journaux. Le jeton n'est jamais en argument ni dans une URL.
- Extrais la logique dans un script testable sous `opencode/` plutôt que de l'écrire dans le YAML. Vérifie que tous les appels de `push_branch` restent couverts.

## Tests, écrits d'abord
Dépôts git locaux temporaires, sans réseau. Vois `opencode/tests/autosave-test.sh` et `opencode/tests/agent-run-wippush-test.sh`. Au moins :
1. avance rapide simple ; 2. rebase propre ; 3. sauvegarde poussée puis `reset --soft` et nouveaux commits sur les mêmes lignes : arbre final de l'agent intact, tous ses commits présents à distance, aucun force-push ; 4. même chose avec `commit --amend` ; 5. commit étranger en conflit : rien d'écrasé, branche de secours créée, code de sortie non nul ; 6. commit étranger dont le message imite `wip(autosave)` : traité comme étranger ; 7. secret détecté : aucun push, secours compris.
Le test 3 doit échouer sur le code actuel : montre-le avant le correctif.

## Règles
- Ne touche pas à `models.txt`, ni aux gardes existantes, ni à la limite de temps ou de silence. Pas d'autre correctif dans cette PR : note ce que tu trouves, ne le corrige pas.
- Lance la suite de tests existante du dépôt, ShellCheck et actionlint s'ils y sont utilisés. Tout doit être vert.
- Licences permissives seulement, aucune nouvelle dépendance attendue.
- Pas de merge, pas de push (le harnais pousse), rien sur `main`. Pour la même raison que le bug : ne réécris pas l'historique de cette branche (`reset`, `amend`, `rebase`).
- Commits petits, auteur `Papa Diop <76528706+LordThiouk@users.noreply.github.com>`. Une commande muette 360 s te fait couper.
- Dernier acte : `/tmp/task_done.md`, première ligne exactement `{"status":"pass"}` ou `{"status":"fail"}`, puis SHA, tests lancés et résultats, limites connues.
