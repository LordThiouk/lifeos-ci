# fr-01, lot C : FFmpeg LGPL, tests uptime, relecture adverse, preuves fraîches (Forge)

Dépôt antenly, branche `isa/fr-01-close-2026-12-25` (PR #104, brouillon). ISA : `MEMORY/WORK/2026-11-02-fr-01-ingestion-live/ISA.md`.
**En cas d'écart entre ce prompt et le plan de Serena, ce prompt prime** (octets : un compteur par cadence, les deux mesurées le même jour ; messages : le PCM de la fenêtre est inclus). Le manifeste garde un champ `state` cohérent avec la ligne d'état, car les outils de mesure le lisent.
Lis d'abord, dans l'ISA, « Plan de correction (Serena, 2026-12-25) » et les constats du 2026-12-25. Règle du lot : **un comportement ne compte que s'il
passe par le vrai worker** (`python3 scripts/ingest/run_worker_v2.py` lancé en processus, sur un serveur de flux local). Une classe testée seule ne prouve rien :
c'est le défaut trouvé par l'audit. Tests d'abord, sans toucher aux seuils de l'ISA, sans affaiblir ni sauter un test existant.
Tous les lots précédents sont commités. Lis `git diff origin/main...HEAD` en entier.

## À faire, dans cet ordre
1. **FFmpeg LGPL**. `Dockerfile.ingest-v2` : étage de compilation depuis une archive source officielle épinglée par version et SHA-256, sans `--enable-gpl` ni `--enable-nonfree`, TLS par une
   bibliothèque compatible, seulement les modules utiles (http, https, hls, icecast, mp3, aac, opus, vorbis, pcm, wav, segment). L'image finale ne contient aucun paquet `ffmpeg` de Debian.
   Ajoute `scripts/ingest/check_ffmpeg_lgpl.sh` : il échoue si `ffmpeg -buildconf` ou `ffmpeg -L` montre GPL ou nonfree. Preuve : `docker build` réel, script lancé **dans l'image**, puis
   une capture HTTP et une HLS locales avec cette image en 8 kHz mono s16le. Colle la sortie de `ffmpeg -buildconf`.
2. **Tests uptime** : les deux tests de `api/tests/ingest/test_ingest_scripts.py` aux dates figées passent par `--as-of` ou des dates relatives. Ne change pas `uptime.py` pour les faire passer.
   Cherche les autres dates figées qui tomberont en panne plus tard.
3. **Relecture adverse** des lots A et B : branchement réel, `kill -9`, fuites de processus, deux lignes d'état pour une fenêtre, double capture, URL ou secret dans un message, accès réseau
   interne par manifeste. Corrige ce qui est démontré, avec un test.
4. Suite complète, puis dernier commit de code. Ensuite seulement, depuis la racine et sur ce commit :
   `ruff check`, `PYTHONPATH=src:../tools/inventory uv run python -m pytest tests/ingest -q -rs` (dans `api/`), les tests de `tools/inventory`, et `uv run python -m antenly_api.ingest.provenance_audit`.
5. **Preuves fraîches** : pour chaque ISC cochée hors ISC-1, 2, 3 et 20, puis ISC-13, 14, 15, 16, 17, 23 et A1 à A6, rejoue sa commande et écris le résultat réel avec
   `ISATool.ts tick --isc … --evidence "…"` (commande et sortie, en nommant le test sur le vrai worker). Une preuve insuffisante : laisse décoché et dis-le. ISC-1, 2, 3 et 20 portent la signature
   de Papa : n'y touche pas. ISC-5, 6 et 8 restent ouvertes. Commite l'ISA seule.
6. Termine par `ISATool.ts verify` et un arbre propre. Le workflow signe le build si tout est à jour.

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
