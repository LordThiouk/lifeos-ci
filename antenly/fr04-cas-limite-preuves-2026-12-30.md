# FR-04 : texte d'ISC-13 validé, cas limite accepté, ISC-13 recoché, 2026-12-30

Dépôt antenly, branche `isa/fr-04-v2-2026-12-21`, tête attendue `41930b39`.
Le script à exécuter est un fichier de notre dépôt lifeos-ci, figé sur un commit et contrôlé par son empreinte.
**Ne le recopie pas et ne le modifie pas** : exécute exactement ces trois commandes, une fois, depuis la racine du dépôt antenly.

```bash
curl -fsSL -o /tmp/isa.sh https://raw.githubusercontent.com/LordThiouk/lifeos-ci/1a64d4929f458b1aff9670140b337d12a18ca449/antenly/fr04-cas-limite-preuves-2026-12-30.sh
echo "64d1665c659dcb3ded144952aefcd0574b7322f8fa964c54b9a8fcae336dd545  /tmp/isa.sh" | sha256sum -c -
bash /tmp/isa.sh
```

Interdits : modifier un autre fichier que l'ISA, l'éditer autrement que par ce script, écrire le carry ou une signature,
modifier du code, réécrire l'historique, pousser, merger, lire le split test, afficher un secret.
Si une commande échoue, ne corrige rien : écris `{"status":"fail"}` puis le message brut dans `/tmp/task_done.md`.
Si tout réussit, écris `{"status":"success"}` puis la sortie.
