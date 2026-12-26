# fr-01 : relecture à blanc, code et sécurité, en lecture seule

Dépôt antenly, branche `isa/fr-01-close-2026-12-25` (PR #104). ISA : `MEMORY/WORK/2026-11-02-fr-01-ingestion-live/ISA.md`.
Les preuves de l'ISA seront refaites après toi : ne juge pas leur fraîcheur. Ton but : trouver **maintenant** ce qui ferait bloquer `verify`.

Lecture seule : aucune modification, aucun commit, push ou merge, aucun workflow lancé, aucune machine distante. Tes essais vont dans `/tmp`. Sortie : aucun secret, IP, e-mail ni URL réelle.
N'ouvre pas `models.txt`, `tools/annotation-clips`, `tools/engine-bench`.

**Ne tue pas ta propre machine** (deux relectures ont été coupées à 11 minutes) : jamais `pkill`, `killall`, `kill -1`, `kill 0`, ni un motif de nom de processus ; arrête seulement le PID exact que tu as lancé. Ne remplis ni le disque ni la mémoire :
pour un disque plein, seulement un lien vers `/dev/full`. Un seul test lourd à la fois, toujours sous `timeout`, sortie dans un fichier. N'arrête aucun conteneur ni service que tu n'as pas lancé.

Un critère ne compte que si le comportement passe par `scripts/ingest/run_worker_v2.py`. Prouve chaque défaut par un essai réel court (le worker refuse la boucle locale par défaut ;
pour un flux local : `ANTENLY_INGEST_ALLOW_PRIVATE_NETWORK=1`). Une commande muette 360 s est coupée. Ne lance pas toute la suite (16 min) : seulement les tests utiles.

Déjà corrigé, à ne pas signaler de nouveau sauf si c'est encore faux : les défauts des runs 51798530250, 51819880348, 51826004884, 51840920626, 51848105345, 51861503233, 51868557507, 51888756773 et 51896664361 (`git log`).
**Commence par le dernier commit, `e9302fd8`, que personne n'a relu** : un journal non écrit garde l'état réellement observé (`observe(..., heard=True)`), un arrêt voulu reste `offline` même avec un échec local, une ligne CSV sans URL est suivie `offline`. **Puis l'avant-dernier** (cinq défauts du verify 51888756773) : échec d'écriture disque au démarrage porté par la ligne d'état suivante (`_journal_failures`) ; absences publiées dans JetStream avec leur propre clé (`_enqueue_absence`, `_absences`, `_record_message_id`) ;
URL inutilisable écartée au chargement et jamais journalisée (`usable_url`, `channel_process`) ; chaîne sans URL utilisable suivie à l'état `offline`, avec et sans flotte ; fenêtre en cours à l'arrêt voulu `offline` (convention de l'ISA, documentée). Attaque ces chemins avec le vrai worker, disque plein (`/dev/full`), catalogue abîmé, bascule, reprise et arrêt pendant une bascule. Docker est disponible : lance les tests `test_worker_v2_jetstream.py` ou un vrai serveur NATS pour la bascule et les absences dans la file (non fait par la relecture précédente).
Choix de conception assumé et documenté (`docs/ingestion-v2.md`) : si un seul serveur perd la file, primaire et secours écoutent tous deux un moment. Ce n'est pas un défaut, sauf si le doublon est compté deux fois ou si la doc dit autre chose.

Cherche, dans cet ordre, en 20 minutes au plus :
0. Le dernier commit, comme dit plus haut. Garde réseau : déjà relue plusieurs fois, un contrôle rapide suffit.
1. **Garde réseau** (`tools/inventory/netguard.py`, `probe.py`, `channel_loop.py`) : contournement par DNS, redirection, segment HLS, `EXT-X-KEY`, IPv6, `CONNECT` vers un port étrange, connexion sans relais, fuite de connexions ou de fils.
2. **Arrêt et reprise** (`runtime.py`, `channel_loop.py`) : `SIGTERM`, `kill -9`, redémarrage rapide, processus orphelins, coûts, états en double ou perdus, `_write_durable` sur disque plein.
3. **Couverture** (`api/src/antenly_api/eval/coverage.py`, `--load`) : doublons, heures entamées, trous, injection par un identifiant de chaîne.
4. **File NATS et bascule** (`jetstream.py`, `fleet.py`, `runtime.py`) : perte, doublon, double capture, secret dans un journal.
5. ISC-13, 14, 15, 16, 17, 23 et A1 à A6 : le code tient-il chaque seuil écrit ?

## /tmp/task_done.md
Première ligne exactement `{"status":"pass"}` si tu n'as aucun défaut réel démontré, sinon `{"status":"fail"}`. Puis chaque défaut : fichier, ligne, essai rejouable, effet, correction proposée. Ensuite les remarques, **PROUVÉ** et **PAS VÉRIFIÉ**.
