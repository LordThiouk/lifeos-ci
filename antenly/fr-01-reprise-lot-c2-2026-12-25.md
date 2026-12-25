# fr-01, lot C2 : relecture adverse et preuves fraîches (Forge)

Dépôt antenly, branche `isa/fr-01-close-2026-12-25` (PR #104, brouillon). ISA : `MEMORY/WORK/2026-11-02-fr-01-ingestion-live/ISA.md`.
**En cas d'écart entre ce prompt et le plan de Serena, ce prompt prime** (octets : un compteur par cadence, les deux mesurées le même jour ; messages : le PCM de la fenêtre est inclus). Le manifeste garde un champ `state` cohérent avec la ligne d'état, car les outils de mesure le lisent.
Lis d'abord, dans l'ISA, « Plan de correction (Serena, 2026-12-25) » et les constats du 2026-12-25. Règle du lot : **un comportement ne compte que s'il
passe par le vrai worker** (`python3 scripts/ingest/run_worker_v2.py` lancé en processus, sur un serveur de flux local). Une classe testée seule ne prouve rien :
c'est le défaut trouvé par l'audit. Tests d'abord, sans toucher aux seuils de l'ISA, sans affaiblir ni sauter un test existant.
Tous les lots précédents sont commités. Lis `git diff origin/main...HEAD` en entier.

## État à la reprise
Les lots A, B et C1 sont finis. Deux commits de Nix les suivent (`git log -3`) : paquets de 20 ms et fin de fenêtre calée sur le son, délai d'ouverture de session, fenêtre inachevée notée `offline` à l'arrêt,
et modules FFmpeg ajoutés à `Dockerfile.ingest-v2` (HLS fMP4 et chiffré, FLV, MP2, AC-3, filtre `asetnsamples`). Relis-les aussi : ils n'ont eu aucun autre relecteur.
Ton temps est compté (80 min). Relecture : 25 min au plus. L'étape 3 (preuves) est la plus importante : commence-la avant la 45e minute. Commite après chaque point.

## À faire, dans cet ordre
0. **Image réelle** (le Dockerfile a changé) : `docker build -f Dockerfile.ingest-v2` en arrière-plan vers un fichier, puis dans l'image : `check_ffmpeg_lgpl.sh`, `ffmpeg -buildconf`, et avec les options du
   worker (`-af aresample=8000,asetnsamples=n=160:p=0`, muxer `segment`) une capture locale HTTP et une HLS. Vérifie aussi que le protocole `https` est présent. Colle ces sorties dans ton rapport.
1. **Relecture adverse** des lots A et B : branchement réel, `kill -9`, fuites de processus, deux lignes d'état pour une fenêtre, double capture, URL ou secret dans un message, accès réseau
   interne par manifeste. Corrige ce qui est démontré, avec un test.
2. Suite complète, puis dernier commit de code. Ensuite seulement, depuis la racine et sur ce commit :
   `ruff check`, `PYTHONPATH=src:../tools/inventory uv run python -m pytest tests/ingest -q -rs` (dans `api/`), les tests de `tools/inventory`, et `uv run python -m antenly_api.ingest.provenance_audit`.
3. **Preuves fraîches** : pour chaque ISC cochée hors ISC-1, 2, 3 et 20, puis ISC-13, 14, 15, 16, 17, 23 et A1 à A6, rejoue sa commande et écris le résultat réel avec
   `ISATool.ts tick --isc … --evidence "…"` (commande et sortie, en nommant le test sur le vrai worker). Une preuve insuffisante : laisse décoché et dis-le. ISC-1, 2, 3 et 20 portent la signature
   de Papa : n'y touche pas. ISC-5, 6 et 8 restent ouvertes. Commite l'ISA seule.
4. Termine par `ISATool.ts verify` et un arbre propre. Le workflow signe le build si tout est à jour.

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
