# FR-04 : ISC-13 décoché après l'écoute de Papa, 2026-12-30

Dépôt antenly, branche `isa/fr-04-v2-2026-12-21`, tête attendue `cf639499`.
Le script à exécuter est un fichier de notre dépôt lifeos-ci, figé sur un commit et contrôlé par son empreinte.
**Ne le recopie pas et ne le modifie pas** : exécute exactement ces trois commandes, une fois, depuis la racine du dépôt antenly.

```bash
curl -fsSL -o /tmp/isa.sh https://raw.githubusercontent.com/LordThiouk/lifeos-ci/421bfb672c92778bbd95e3e2fc17d394a5b6764e/antenly/fr04-ecoute-decoche-2026-12-30.sh
echo "757bdb1eb1d5938998c2f704e70552ce33ca12b7489548b69a0931f0ccb7ea0a  /tmp/isa.sh" | sha256sum -c -
bash /tmp/isa.sh
```

Interdits : modifier un autre fichier que l'ISA, l'éditer autrement que par ce script, écrire le carry ou une signature,
modifier du code, réécrire l'historique, pousser, merger, lire le split test, afficher un secret.
Si une commande échoue, ne corrige rien : écris `{"status":"fail"}` puis le message brut dans `/tmp/task_done.md`.
Si tout réussit, écris `{"status":"success"}` puis la sortie.
