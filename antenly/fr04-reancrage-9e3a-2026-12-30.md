# FR-04 : preuves périmées rejouées sur la tête (garde du build), 2026-12-30

Dépôt antenly, branche `isa/fr-04-v2-2026-12-21`, tête attendue `9e3aaaa1`.
Le script à exécuter est un fichier de notre dépôt lifeos-ci, figé sur un commit et contrôlé par son empreinte.
**Ne le recopie pas et ne le modifie pas** : exécute exactement ces trois commandes, une fois, depuis la racine du dépôt antenly.

```bash
curl -fsSL -o /tmp/isa.sh https://raw.githubusercontent.com/LordThiouk/lifeos-ci/ef1817b83cd1494feda0e333276602b0f4bc0a39/antenly/fr04-reancrage-9e3a-2026-12-30.sh
echo "bd6b5468e3bf889f3a33f64a61146cb85e30da049a8ea9e9cc934d653c38e3ad  /tmp/isa.sh" | sha256sum -c -
bash /tmp/isa.sh
```

Interdits : modifier un autre fichier que l'ISA, l'éditer autrement que par ce script, écrire le carry ou une signature,
modifier du code, réécrire l'historique, pousser, merger, lire le split test, afficher un secret.
Si une commande échoue, ne corrige rien : écris `{"status":"fail"}` puis le message brut dans `/tmp/task_done.md`.
Si tout réussit, écris `{"status":"success"}` puis la sortie.
