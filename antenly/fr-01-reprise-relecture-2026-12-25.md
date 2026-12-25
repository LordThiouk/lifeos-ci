# fr-01 : relecture à blanc, code et sécurité, en lecture seule

Dépôt antenly, branche `isa/fr-01-close-2026-12-25` (PR #104). ISA : `MEMORY/WORK/2026-11-02-fr-01-ingestion-live/ISA.md`.
Les preuves de l'ISA seront refaites après toi : ne juge pas leur fraîcheur. Ton but : trouver **maintenant** ce qui ferait bloquer `verify`.

Lecture seule : aucune modification, aucun commit, push ou merge, aucun workflow lancé, aucune machine distante. Tes essais vont dans `/tmp`. Sortie : aucun secret, IP, e-mail ni URL réelle.
N'ouvre pas `models.txt`, `tools/annotation-clips`, `tools/engine-bench`.

Un critère ne compte que si le comportement passe par `scripts/ingest/run_worker_v2.py`. Prouve chaque défaut par un essai réel court (le worker refuse la boucle locale par défaut ;
pour un flux local : `ANTENLY_INGEST_ALLOW_PRIVATE_NETWORK=1`). Une commande muette 360 s est coupée. Ne lance pas toute la suite (16 min) : seulement les tests utiles.

Cherche, dans cet ordre, en 35 minutes au plus :
1. **Garde réseau** (`tools/inventory/netguard.py`, `probe.py`, `channel_loop.py`) : contournement par DNS, redirection, segment HLS, `EXT-X-KEY`, IPv6, `CONNECT` vers un port étrange, connexion sans relais, fuite de connexions ou de fils.
2. **Arrêt et reprise** (`runtime.py`, `channel_loop.py`) : `SIGTERM`, `kill -9`, redémarrage rapide, processus orphelins, coûts, états en double ou perdus, `_write_durable` sur disque plein.
3. **Couverture** (`api/src/antenly_api/eval/coverage.py`, `--load`) : doublons, heures entamées, trous, injection par un identifiant de chaîne.
4. **File NATS et bascule** (`jetstream.py`, `fleet.py`, `runtime.py`) : perte, doublon, double capture, secret dans un journal.
5. ISC-13, 14, 15, 16, 17, 23 et A1 à A6 : le code tient-il chaque seuil écrit ?

## /tmp/task_done.md
Première ligne exactement `{"status":"pass"}` si tu n'as aucun défaut réel démontré, sinon `{"status":"fail"}`. Puis chaque défaut : fichier, ligne, essai rejouable, effet, correction proposée. Ensuite les remarques, **PROUVÉ** et **PAS VÉRIFIÉ**.
