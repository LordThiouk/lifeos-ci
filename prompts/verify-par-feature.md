# Chantier : verify par feature (lifeos-ci)

Demande de Papa (2026-12-02 02:59 Dakar) : les verify (forge-audit, silas, code-review) expirent ou butent sur le quota des modèles gratuits parce qu'un seul run relit 20 à 157 ISC. Objectif : des verify rapides et fiables avec modèles gratuits, en découpant par feature d'ISA.

Tu travailles sur la branche courante de lifeos-ci (jamais main). Tu peux committer ; pas de push sur main, pas de merge. Ne touche pas aux dépôts Galass. HF_TOKEN réservé Antenly : ne jamais le transmettre.

## À livrer
1. **Découpe par feature** : un script (bun/TS ou bash) qui lit un ISA (`## Features` → sections `### F<n> · ...` et leurs lignes ISC), et sort la liste des features avec leurs ISC. Les features de moins de 3 ISC sont regroupées avec leur voisine. Tester sur les ISA Galass existantes (Driver lot : 4 features F0–F3 ; backend lot : F0–F7 + F2.1).
2. **Filtre diff** : ne retenir que les features dont les fichiers ou preuves ont changé par rapport à `main` du dépôt cible (ou au dernier verdict en cache).
3. **Contrôles mécaniques sans modèle** (dans le workflow, avant opencode) : tests (flutter test / PHPUnit selon le dépôt, Flutter 3.44.8), analyse statique, goldens existants relancés (jamais régénérés), existence et ancrage des preuves au SHA, scan de secrets. Résultat injecté dans le prompt du modèle comme fait établi.
4. **Paramètre `feature`** pour fr-verify-forge-audit, fr-verify-silas, fr-verify-code-review : le modèle ne relit que les ISC, fichiers et preuves de cette feature. Timeout par défaut 15 min.
5. **Cache des verdicts** : verdict stocké par (ISA, feature, rôle, hash des fichiers de la feature). Si seuls l'ISA ou le carry changent, le PASS est réutilisé.
6. **Quota = rouge** : un run dont le statut opencode est quota, timeout, vide ou erreur doit finir en échec (jamais vert sans `task_done.md` verdict PASS/BLOCK explicite).
7. **Rassembleur par ISA** : workflow ou script qui combine les verdicts des features → PASS global seulement si toutes PASS ; sinon BLOCK avec la liste des features. C'est ce verdict que lira Max.
8. **Ordre des modèles** : `deepseek-v4.1-flash-free` en premier pour les verify (c'est celui qui rend des verdicts), repli automatique sur le suivant de models.txt.
9. Verify toujours en lecture seule sur la cible ; état sur `verify/*` uniquement.

## Preuves attendues dans task_done.md
- Liste des fichiers modifiés + commits.
- Sortie du script de découpe sur l'ISA Driver lot et l'ISA backend lot.
- Tests du script et de la porte quota (un cas quota simulé → échec).
- Commande exacte de dispatch pour le pilote : Forge sur Driver lot, une feature par run, branche `integration/driver-ms-lot-20261129`.
- Première ligne de task_done.md : `{"status":"pass"}` ou `{"status":"fail"}`.

Ne mets aucun secret, URL de flux ou IP dans les fichiers.
