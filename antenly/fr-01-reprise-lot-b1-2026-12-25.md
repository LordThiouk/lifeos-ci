# fr-01, lot B1 : cadence et octets par cadence (Engineer)

Dépôt antenly, branche `isa/fr-01-close-2026-12-25` (PR #104, brouillon). ISA : `MEMORY/WORK/2026-11-02-fr-01-ingestion-live/ISA.md`.
**En cas d'écart entre ce prompt et le plan de Serena, ce prompt prime** (octets : un compteur par cadence, les deux mesurées le même jour ; messages : le PCM de la fenêtre est inclus). Le manifeste garde un champ `state` cohérent avec la ligne d'état, car les outils de mesure le lisent.
Lis d'abord, dans l'ISA, « Plan de correction (Serena, 2026-12-25) » et les constats du 2026-12-25. Règle du lot : **un comportement ne compte que s'il
passe par le vrai worker** (`python3 scripts/ingest/run_worker_v2.py` lancé en processus, sur un serveur de flux local). Une classe testée seule ne prouve rien :
c'est le défaut trouvé par l'audit. Tests d'abord, sans toucher aux seuils de l'ISA, sans affaiblir ni sauter un test existant.
Les lots précédents sont commités : lis `git log` et `git diff origin/main...HEAD`, continue sans le refaire. S'il est incomplet, finis-le d'abord.

## À faire
1. **Cadence par chaîne (ISC-14)**. Le worker lit longueur de fenêtre, intervalle entre débuts de fenêtre et délai d'attente audio pour chaque chaîne, avec la même validation que
   l'API (même fonction, pas une copie), et prend un changement en compte **sans redémarrage**. Mesure sur le vrai worker : 100 fenêtres consécutives, longueur et intervalle à
   ±100 ms. Une cadence invalide est refusée en nommant le champ ; l'ancienne reste active.
2. **Octets par cadence (ISC-20)**. Chaque cadence a son propre compteur : seuls les octets des fenêtres réellement traitées à cette cadence comptent. À 30 s d'intervalle et
   10 s de fenêtre, ce n'est pas le même volume qu'à 10 s. Jamais les mêmes octets ajoutés aux deux, jamais de valeur déduite de l'autre par calcul. Test avec valeurs attendues
   comptées à part. Documente la définition dans `cost_report.py`. Une courte mesure n'est pas les 24 h exigées : dis-le, ne coche pas ISC-20 et n'y touche pas.

Pour finir : `ruff check .` dans `api/`, tout `tests/ingest` sans régression (les 2 tests `uptime` restent au lot C). Lance la suite complète une seule fois, à la fin : elle dure 4 min.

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
