# FR-04 : ISC-13 décoché et décision option A, 2026-12-30

Dépôt antenly, branche `isa/fr-04-v2-2026-12-21`, tête attendue `3bc392d4`.
Le script à exécuter est un fichier de notre dépôt lifeos-ci, figé sur un commit et contrôlé par son empreinte.
**Ne le recopie pas et ne le modifie pas** : exécute exactement ces trois commandes, une fois, depuis la racine du dépôt antenly.

```bash
curl -fsSL -o /tmp/isa.sh https://raw.githubusercontent.com/LordThiouk/lifeos-ci/5a2905f319ab6b6869c8fcd31a454ee9fce21be0/antenly/fr04-optiona-decoche-2026-12-30.sh
echo "53bd128583601de6887c25a286e43bb5b2fbae2d4a4862c9d6e0486fd1fb94c6  /tmp/isa.sh" | sha256sum -c -
bash /tmp/isa.sh
```

Interdits : modifier un autre fichier que l'ISA, l'éditer autrement que par ce script, écrire le carry ou une signature,
modifier du code, réécrire l'historique, pousser, merger, lire le split test, afficher un secret.
Si une commande échoue, ne corrige rien : écris `{"status":"fail"}` puis le message brut dans `/tmp/task_done.md`.
Si tout réussit, écris `{"status":"success"}` puis la sortie.
