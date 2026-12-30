# FR-04 : ISC-13 recoché et preuves rejouées sur la tête, 2026-12-30

Dépôt antenly, branche `isa/fr-04-v2-2026-12-21`, tête attendue `7c2028fd`.
Le script à exécuter est un fichier de notre dépôt lifeos-ci, figé sur un commit et contrôlé par son empreinte.
**Ne le recopie pas et ne le modifie pas** : exécute exactement ces trois commandes, une fois, depuis la racine du dépôt antenly.

```bash
curl -fsSL -o /tmp/isa.sh https://raw.githubusercontent.com/LordThiouk/lifeos-ci/916dc9990b9e599f223882b1eacfa7128529858d/antenly/fr04-optiona-preuves-2026-12-30.sh
echo "f02b25a4916ed3029d4641de60936b9376be15955dcb1aac3cfee40a6cf39b3f  /tmp/isa.sh" | sha256sum -c -
bash /tmp/isa.sh
```

Interdits : modifier un autre fichier que l'ISA, l'éditer autrement que par ce script, écrire le carry ou une signature,
modifier du code, réécrire l'historique, pousser, merger, lire le split test, afficher un secret.
Si une commande échoue, ne corrige rien : écris `{"status":"fail"}` puis le message brut dans `/tmp/task_done.md`.
Si tout réussit, écris `{"status":"success"}` puis la sortie.
