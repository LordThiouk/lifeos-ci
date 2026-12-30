# FR-04 : citations de l'ISA (section Decisions), 2026-12-30

Dépôt antenly, branche `isa/fr-04-citations-tmp-2026-12-30`, tête attendue `4b91a8b2`.
Le script à exécuter est un fichier de notre dépôt lifeos-ci, figé sur un commit et contrôlé par son empreinte.
**Ne le recopie pas et ne le modifie pas** : exécute exactement ces trois commandes, une fois, depuis la racine du dépôt antenly.

```bash
curl -fsSL -o /tmp/isa.sh https://raw.githubusercontent.com/LordThiouk/lifeos-ci/839b69db5b0b2c5218dfa3805a07333ee4b186d5/antenly/fr04-citations-2026-12-30.sh
echo "d139efdefffcb41dc7e5ec2a9f4a381b76a49a9728c95b49934ceadef08804cc  /tmp/isa.sh" | sha256sum -c -
bash /tmp/isa.sh
```

Interdits : modifier un autre fichier que l'ISA, l'éditer autrement que par ce script, écrire le carry ou une signature,
modifier du code, réécrire l'historique, pousser, merger, lire le split test, afficher un secret.
Si une commande échoue, ne corrige rien : écris `{"status":"fail"}` puis le message brut dans `/tmp/task_done.md`.
Si tout réussit, écris `{"status":"success"}` puis la sortie.
