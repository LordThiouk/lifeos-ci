# fr-01, lot C1 : démarrage sans NATS, FFmpeg LGPL, tests uptime (Forge)

Dépôt antenly, branche `isa/fr-01-close-2026-12-25` (PR #104, brouillon). ISA : `MEMORY/WORK/2026-11-02-fr-01-ingestion-live/ISA.md`.
**En cas d'écart entre ce prompt et le plan de Serena, ce prompt prime** (octets : un compteur par cadence, les deux mesurées le même jour ; messages : le PCM de la fenêtre est inclus). Le manifeste garde un champ `state` cohérent avec la ligne d'état, car les outils de mesure le lisent.
Lis d'abord, dans l'ISA, « Plan de correction (Serena, 2026-12-25) » et les constats du 2026-12-25. Règle du lot : **un comportement ne compte que s'il
passe par le vrai worker** (`python3 scripts/ingest/run_worker_v2.py` lancé en processus, sur un serveur de flux local). Une classe testée seule ne prouve rien :
c'est le défaut trouvé par l'audit. Tests d'abord, sans toucher aux seuils de l'ISA, sans affaiblir ni sauter un test existant.
Tous les lots précédents sont commités. Lis `git diff origin/main...HEAD` en entier.

## À faire, dans cet ordre. Commite après chaque point, aucune commande de plus de 5 minutes
1. **NATS injoignable au démarrage = aucune capture** (reproduit le 2026-12-25 sur `e27c469d`). Le vrai worker lancé en flotte (`config/ingest-fleet.json`, serveur `sn-dakar-1`)
   avec une file qui refuse la connexion n'ouvre aucun flux en 40 s : `active_channels` reste vide. Cause : `_reconcile_fleet` rend la main tant que `connected` est faux.
   La file ne doit jamais bloquer l'écoute. Attendu : passé le délai d'attente initial (5 s), le **primaire** capture ses chaînes et garde ses fenêtres dans la file bornée ; un **secours** ne
   démarre rien sans file. Au retour de la file, une seule machine capture chaque chaîne et aucune fenêtre n'est en double (même `message_id`). Test avec le vrai worker : file absente au départ,
   capture prouvée, puis file démarrée et fenêtres reçues. Les traces d'erreur de `nats-py` ne doivent ni remplir le journal ni montrer l'adresse de la file : donne un `error_cb` sobre.
2. **Vieux heartbeats** : le consommateur relit tout le stream (`DeliverPolicy.ALL`) et date chaque message de sa réception. Au redémarrage, une machine morte depuis 4 min peut paraître vivante.
   Juge la fraîcheur sur `sent_utc` ou l'heure du serveur NATS, avec un test.
3. **FFmpeg LGPL**. `Dockerfile.ingest-v2` : étage de compilation depuis une archive source officielle épinglée par version et SHA-256, sans `--enable-gpl` ni `--enable-nonfree`, TLS par une
   bibliothèque compatible, seulement les modules utiles (http, https, hls, icecast, mp3, aac, opus, vorbis, pcm, wav, segment). L'image finale ne contient aucun paquet `ffmpeg` de Debian.
   Ajoute `scripts/ingest/check_ffmpeg_lgpl.sh` : il échoue si `ffmpeg -buildconf` ou `ffmpeg -L` montre GPL ou nonfree. Preuve : `docker build` réel, script lancé **dans l'image**, puis
   une capture HTTP et une HLS locales avec cette image en 8 kHz mono s16le. Colle la sortie de `ffmpeg -buildconf`.
4. **Tests uptime** : les deux tests de `api/tests/ingest/test_ingest_scripts.py` aux dates figées passent par `--as-of` ou des dates relatives. Ne change pas `uptime.py` pour les faire passer.
   Cherche les autres dates figées qui tomberont en panne plus tard.

Pour finir : `ruff check .` dans `api/`, puis `tests/ingest` par petits groupes de fichiers, tous une fois. Colle les lignes de résultat finales. Un test rouge = `fail`.
Ne coche aucune ISC : les preuves sont au lot C2.
`test_worker_v2_cadence.py` est rouge et traité à part après toi : ne touche ni ce fichier de test, ni `ffmpeg_tap.py`, ni les bornes de fenêtre. Signale-le sans le compter comme ton échec.

## Règles
- **Journaux publics** : aucun secret, jeton, IP, e-mail, nom de fichier audio ni URL de flux réelle. Chiffres agrégés. Sorties bavardes dans `/tmp/*.log`.
- `ISA.md` uniquement par `bun ../lifeos/LIFEOS/TOOLS/ISATool.ts`. Ne reformule aucun critère. Ne touche jamais `fullrun-carry.json`, `.fullrun`,
  `models.txt`, `tools/annotation-clips`, `tools/engine-bench`, la segmentation (PR #100), le catalogue (PR #103), les directs sociaux (PR #105).
- Aucun fichier de travail (prompt, plan, journal, capture audio, binaire) dans le dépôt. `phase:` reste `verify`.
- Petits commits, auteur `Papa Diop <76528706+LordThiouk@users.noreply.github.com>`. Jamais `reset` vers un ancien commit, `--amend`, `rebase`, `stash` : une sauvegarde automatique committe
  pendant ton travail. Pas de push (le harnais pousse), pas de merge, aucun workflow lancé, aucune machine distante contactée.
- Licences permissives seulement (MIT, Apache-2.0, BSD, ISC), FFmpeg LGPL ; 0 GPL/AGPL ; clean-room. Aucune liste de chaînes en dur.
- Une commande muette 360 s te fait couper : lance les longues vers un fichier, une ligne d'avancement par minute. Garde 10 min pour conclure.

## /tmp/task_done.md (dernier acte, une seule écriture)
Première ligne exactement `{"status":"pass"}` si ta part est finie et verte, sinon `{"status":"fail"}`. Puis : SHA, ce qui est branché (fichier et ligne),
tests passés, échoués, sautés avec raison, PROUVÉ séparé de PAS VÉRIFIÉ.
