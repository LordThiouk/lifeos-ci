# fr-01, lot B : cadence, octets par cadence, JetStream, bascule par région (Engineer)

Dépôt antenly, branche `isa/fr-01-close-2026-12-25` (PR #104, brouillon). ISA : `MEMORY/WORK/2026-11-02-fr-01-ingestion-live/ISA.md`.
**En cas d'écart entre ce prompt et le plan de Serena, ce prompt prime** (octets : un compteur par cadence, les deux mesurées le même jour ; messages : le PCM de la fenêtre est inclus). Le manifeste garde un champ `state` cohérent avec la ligne d'état, car les outils de mesure le lisent.
Lis d'abord, dans l'ISA, « Plan de correction (Serena, 2026-12-25) » et les constats du 2026-12-25. Règle du lot : **un comportement ne compte que s'il
passe par le vrai worker** (`python3 scripts/ingest/run_worker_v2.py` lancé en processus, sur un serveur de flux local). Une classe testée seule ne prouve rien :
c'est le défaut trouvé par l'audit. Tests d'abord, sans toucher aux seuils de l'ISA, sans affaiblir ni sauter un test existant.
Le lot A est commité : lis `git log` et `git diff origin/main...HEAD`, continue sans le refaire. S'il est incomplet, finis-le d'abord.

## D'abord : corriger le lot A (relecture du 2026-12-25)
a. `runtime.py`, `_emit_state_window` range un segment dans une fenêtre d'après l'instant de sa fermeture. Un segment de 10 s non aligné sur l'heure UTC, ou en retard de quelques dixièmes,
   laisse des fenêtres vides, donc de faux `timeout` sur un flux sain. Utilise l'intervalle réel du son (début, fin) et un court délai de grâce avant publication. Test : 5 min de flux continu
   décalé et irrégulier, 0 fenêtre `timeout`.
b. `channel_loop.py`, `connect` coupe la capture dès 10 s de silence. Une chaîne à une seule source perd alors du son à chaque silence. Essaie l'URL suivante seulement s'il y en a une, et ne crée
   aucun trou de plus de 300 s. Test avec une seule source : silence de 60 s puis son, aucune reconnexion.
c. La liste de télémétrie du superviseur (`_telemetry`) grandit sans fin sur une longue durée : borne-la ou vide-la après lecture, avec un test.
d. Le superviseur ne doit jamais télécharger un manifeste dans sa boucle de surveillance (`_owner_of`) : une source lente y bloquerait toutes les chaînes.

## À faire
1. **Cadence par chaîne (ISC-14)**. Le worker lit longueur de fenêtre, intervalle entre débuts de fenêtre et délai d'attente audio pour chaque chaîne, avec la même validation que
   l'API (même fonction, pas une copie), et prend un changement en compte **sans redémarrage**. Mesure sur le vrai worker : 100 fenêtres consécutives, longueur et intervalle à
   ±100 ms. Une cadence invalide est refusée en nommant le champ ; l'ancienne reste active.
2. **Octets par cadence (ISC-20)**. Chaque cadence a son propre compteur : seuls les octets des fenêtres réellement traitées à cette cadence comptent. À 30 s d'intervalle et
   10 s de fenêtre, ce n'est pas le même volume qu'à 10 s. Jamais les mêmes octets ajoutés aux deux, jamais de valeur déduite de l'autre par calcul. Test avec valeurs attendues
   comptées à part. Documente la définition dans `cost_report.py`. Une courte mesure n'est pas les 24 h exigées : dis-le, ne coche pas ISC-20 et n'y touche pas.
3. **NATS JetStream**. Publie chaque fenêtre depuis le vrai worker : stream et sujets nommés dans la configuration, schéma versionné et validé, identifiant de message stable
   (déduplication), accusé attendu, rétention et taille bornées. Client `nats-py` (Apache-2.0, vérifie licence et API dans le paquet installé). Contenu : chaîne, début, fin, état,
   type de source, type de média, région, serveur, cadence, octets, et le PCM 8 kHz mono s16le de la fenêtre pour le moteur ; stockage en mémoire et durée de vie courte pour
   respecter A3 (aucun audio brut gardé). Jamais d'URL complète, de jeton ni de mot de passe dans un message ou un journal. Identifiants par variables d'environnement.
   File injoignable : la capture continue, tampon borné, reprise, pertes comptées et visibles. Preuve : vrai serveur `nats:2.10.22-alpine` lancé dans le job, worker réel, consommateur
   durable, 0 perte et 0 doublon sur 100 fenêtres, puis coupure et retour du serveur. Sans Docker : test compté non prouvé, jamais remplacé par un faux.
4. **Bascule par région (ISC-23)**. Branche `RegionFailover` dans le superviseur : nom du serveur, flotte et régions dans un fichier de configuration (noms logiques, pas d'adresse),
   signes de vie échangés par JetStream. Preuve : trois superviseurs en vrais processus (primaire et secours d'une région, plus une autre région), `kill -9` du primaire, toutes ses chaînes
   reprises par le secours en 60 s au plus, 0 fenêtre perdue dans l'autre région, bascule tracée avec région et serveur. Quand le primaire revient, jamais deux captures de la même
   chaîne. Une file coupée ne doit pas faire croire que tous les serveurs sont morts.
5. Mets à jour `docker-compose.ingest-v2.yml` et la doc d'exploitation. `ruff check` puis tout `tests/ingest`, sans régression.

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
