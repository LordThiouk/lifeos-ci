# fr-01 : relecture à blanc, code et sécurité, en lecture seule

Dépôt antenly, branche `isa/fr-01-close-2026-12-25` (PR #104). ISA : `MEMORY/WORK/2026-11-02-fr-01-ingestion-live/ISA.md`.
Les preuves de l'ISA seront refaites après toi : ne juge pas leur fraîcheur. Ton but : trouver **maintenant** ce qui ferait bloquer `verify`.

Lecture seule : aucune modification, aucun commit, push ou merge, aucun workflow lancé, aucune machine distante. Tes essais vont dans `/tmp`. Sortie : aucun secret, IP, e-mail ni URL réelle.
N'ouvre pas `models.txt`, `tools/annotation-clips`, `tools/engine-bench`.

**Ne tue pas ta propre machine** (deux relectures ont été coupées à 11 minutes) : jamais `pkill`, `killall`, `kill -1`, `kill 0`, ni un motif de nom de processus ; arrête seulement le PID exact que tu as lancé. Ne remplis ni le disque ni la mémoire :
pour un disque plein, seulement un lien vers `/dev/full`. Un seul test lourd à la fois, toujours sous `timeout`, sortie dans un fichier. N'arrête aucun conteneur ni service que tu n'as pas lancé.

Un critère ne compte que si le comportement passe par `scripts/ingest/run_worker_v2.py`. Prouve chaque défaut par un essai réel court (le worker refuse la boucle locale par défaut ;
pour un flux local : `ANTENLY_INGEST_ALLOW_PRIVATE_NETWORK=1`). Une commande muette 360 s est coupée. Ne lance pas toute la suite (16 min) : seulement les tests utiles.

Déjà corrigé, à ne pas signaler de nouveau sauf si c'est encore faux : les défauts des runs 51798530250, 51819880348, 51826004884, 51840920626, 51848105345, 51861503233, 51868557507, 51888756773, 51896664361, 51952897679, 51963544986, 51969796519, 51977450690 et 51980485564 (`git log`).
**Commence par `2757bf68`, que personne n'a relu** (relecture 51980485564) : dossier de données entier plein (`JsonlWriter.write` avec verrou et annulation, `IngestWriters._trace`, `flush_costs`). **Puis `8d4fa5cc`** (relecture 51977450690) : une URL écartée est réessayée quand tout le reste a échoué (`PoolWorker.cycle`), et une chaîne à bout de relances est relancée au rythme du délai maximal (`_maybe_restart`). **Puis `d88144c0`** (relecture 51969796519) : une reprise plus longue que le délai ne cache plus une source morte (`observe`, branche `resuming`), et les tests lisent `ps -ww`. **Puis `ac502029`** (relecture 51963544986) : pendant la reprise après une panne locale, le délai avant `unavailable` court déjà (`resuming`, `RESUMING_LOCATIONS`), et `--limit` compte des chaînes, pas des lignes. **Puis `3472e92a`** (verify 51952897679, ISC-15) : panne de disque, de mémoire ou de ffmpeg reconnue (`local_error`, `local_kind`), attente avec essai d'écriture (`wait_local_recovery`, `_disk_writable`), reprise sur la même URL, processus de chaîne mort (`_crash_failure`), chien de garde suspendu (`_waiting_for_machine`), restes audio purgés après `kill -9`, journal d'états relu par blocs (`_note_published`), dossier audio sûr (`audio_folder`). Cherche surtout : une source vraiment morte qui serait cachée par une panne locale, une chaîne qui ne reprend jamais, une attente qui ne s'arrête pas à l'arrêt du worker, la cadence à intervalle, une flotte. `sudo -n mount -t tmpfs` permet un vrai petit disque. Puis la fusion de `main` (`5095b23a`, `100b0c34`) :
URL inutilisable écartée au chargement et jamais journalisée (`usable_url`, `channel_process`) ; chaîne sans URL utilisable suivie à l'état `offline`, avec et sans flotte ; fenêtre en cours à l'arrêt voulu `offline` (convention de l'ISA, documentée). Attaque ces chemins avec le vrai worker, disque plein (`/dev/full`), catalogue abîmé, bascule, reprise et arrêt pendant une bascule. Installe les dépendances avec `cd api && uv sync` avant tout (réseau ouvert ; ne force pas le mode hors ligne). Docker est disponible : lance les tests `test_worker_v2_jetstream.py` ou un vrai serveur NATS pour la bascule et les absences dans la file (non fait par la relecture précédente).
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
