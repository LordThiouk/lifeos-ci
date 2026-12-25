# fr-01, lot B3 : corrections de la cadence et relecture de JetStream et de la bascule (Forge)

Dépôt antenly, branche `isa/fr-01-close-2026-12-25` (PR #104, brouillon). ISA : `MEMORY/WORK/2026-11-02-fr-01-ingestion-live/ISA.md`.
**En cas d'écart entre ce prompt et le plan de Serena, ce prompt prime** (octets : un compteur par cadence, les deux mesurées le même jour ; messages : le PCM de la fenêtre est inclus). Le manifeste garde un champ `state` cohérent avec la ligne d'état, car les outils de mesure le lisent.
Lis d'abord, dans l'ISA, « Plan de correction (Serena, 2026-12-25) » et les constats du 2026-12-25. Règle du lot : **un comportement ne compte que s'il
passe par le vrai worker** (`python3 scripts/ingest/run_worker_v2.py` lancé en processus, sur un serveur de flux local). Une classe testée seule ne prouve rien :
c'est le défaut trouvé par l'audit. Tests d'abord, sans toucher aux seuils de l'ISA, sans affaiblir ni sauter un test existant.
Les lots précédents sont commités : lis `git log` et `git diff origin/main...HEAD`, continue sans le refaire. S'il est incomplet, finis-le d'abord.

## Défauts constatés, à corriger avec un test chacun
1. **Première fenêtre de longueur nulle** (reproduit 3 fois sur 3 sur une machine à 2 cœurs, ffmpeg 6.1.1, Python 3.13). 4 tests de `test_worker_v2_cadence.py` échouent. Cause : dans
   `ffmpeg_tap.py`, `poll_ready` prend pour début du premier segment l'instant où le fichier est **vu**. Si le fichier est vu tard, ce début dépasse la fin (`mtime`) et la durée est ramenée à zéro.
   Le début doit venir de la fin moins la durée audio, ou de l'ouverture réelle, le plus tôt des deux. Rejoue ces tests 5 fois de suite, y compris sous charge (`nice` et deux boucles actives).
2. **États entre deux fenêtres prévues**. Avec un intervalle plus long que la fenêtre (10 s toutes les 30 s), deux fenêtres UTC sur trois n'ont pas de son par construction. Le superviseur les
   classe `timeout` puis `unavailable` sur une chaîne saine. Garde une ligne par fenêtre de 10 s et les cinq états seulement : hors fenêtre prévue, reporte le dernier état mesuré avec un champ
   `sampled: false` ; une fenêtre prévue mais manquée compte comme un arrêt, et l'arrêt réel finit toujours `unavailable` en 60 s au plus après la première fenêtre manquée. `coverage` et `uptime`
   ne doivent pas présenter une fenêtre non échantillonnée comme écoutée : publie les deux nombres. Test réel sur 3 min à 10 s et 30 s, puis coupure.
3. **Segments plus courts ou plus longs que 10 s** : vérifie que l'attribution aux fenêtres de 10 s reste juste avec une cadence de 0,5 s et de 30 s.
4. **Mesure des deux cadences le même jour (ISC-20)** : une chaîne n'a qu'une cadence en vigueur. Montre par un test comment deux mesures réelles de la même chaîne-heure (deux workers, une cadence
   chacun, journaux séparés) entrent dans `cost_report.py` sans collision, et documente la commande. Ne coche pas ISC-20.
5. **Relecture du lot B2** (JetStream, bascule par région) : lis le code et les tests en cherchant ce qui casserait en vrai. Points obligatoires : `kill -9` du primaire, retour du primaire sans double
   capture, coupure de la file sans fausse bascule, aucune URL ni mot de passe dans un message ou un journal, PCM à durée de vie courte et en mémoire, 0 perte et 0 doublon, taille de message
   sous la limite du serveur pour une fenêtre de 30 s, capture jamais bloquée par la file. Le schéma accepte un sixième état, `online` : l'ISA n'en a que cinq, retire-le.
   Corrige ce qui est démontré.
6. **Durée des tests** : la suite dépasse 11 min, dont 5 pour un seul test. Raccourcis l'attente sans perdre la preuve (fenêtres plus courtes), objectif 8 min. Ne supprime aucun test.

Pour finir : `ruff check .` dans `api/`, puis tout `tests/ingest` une fois (les 2 tests `uptime` restent au lot C). Colle la ligne de résultat finale dans ton rapport. Un test rouge = `fail`.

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

## Ajouts après la fin du lot B2

- Le lot B2 s'est arrêté au plafond de temps ; son code est commité et `test_worker_v2_jetstream.py` est passé contre un vrai
  NATS (3 tests verts). La relance des autres tests `worker_v2` après ce changement n'a PAS abouti : fais-la en premier.
- `docker-compose.ingest-v2.yml` contient un mot de passe NATS par défaut écrit en clair : rends `NATS_PASSWORD` obligatoire
  (`${NATS_PASSWORD:?...}`), sans valeur par défaut, et mets à jour `docs/ingestion-v2.md`.
- Gère ton temps : commite après chaque point terminé, lance les fichiers de tests par petits groupes et ne laisse jamais une
  commande dépasser 5 minutes. Priorité : points 1, 2, 3, puis relecture JetStream/bascule, puis le reste.
