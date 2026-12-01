# Nettoyage fichier image temporaire de test PHPUnit (Galass_backend)

Lors du timeout du run `s2-backend-verify-cr`, le commit WIP `158df72d0` a ajouté une image temporaire générée par PHPUnit :
`core/assets/images/driver/6b0efa5ed5c121796143710.jpg`

## Action unique
1. Vérifie que `core/assets/images/driver/6b0efa5ed5c121796143710.jpg` existe sur la branche courante `integration/ms-lot-20261129`.
2. Supprime UNIQUEMENT ce fichier avec `git rm core/assets/images/driver/6b0efa5ed5c121796143710.jpg`.
3. Ne touche à aucun autre fichier, ne modifie pas `ISA.md` ni `fullrun-carry.json`, ne fais ni `git reset` ni `git push --force`.
4. Commite avec le message : `chore(test): supprimer image temporaire PHPUnit ajoutée par WIP s2-backend-verify-cr`
5. Écris `/tmp/task_done.md` avec un résumé court confirmant la suppression et le SHA du commit.