# Serena — plan de build de l'ISA « catalogue de référence » (plan seulement, aucun code)

Dépôt antenly, branche `isa/reference-catalog-2026-12-25` (PR #103, brouillon). ISA : `MEMORY/WORK/2026-11-02-reference-catalog/ISA.md`.
À lancer seulement après la signature de Vera. Sources de vérité : `docs/audit-coverage-2026-11-10.md` > `docs/PRD.md` > ISA.

## Ta mission : Serena seule (plan / architecture)
1. Garde-fous, sinon arrêt en `fail` : dépôt propre ; `git diff --name-only 0597276 HEAD` ne liste que
   `MEMORY/WORK/2026-11-02-reference-catalog/fullrun-carry.json` ; dans ce fichier, l'étape de Vera est `pass`.
2. Lis l'ISA, le code existant (`api/src/`, `engine/crates/`, `migrations/`), `docs/PRD.md`, `CLEANROOM.md` et `docs/research/`.
3. Écris UN fichier : `MEMORY/WORK/2026-11-02-reference-catalog/PLAN-SERENA-2026-12-25.md`, 120 lignes au plus, en français simple :
   - Architecture : schéma œuvre, identifiant interne immuable, provenance, empreintes, fusion sous revue, dédup par contenu, schéma de métadonnées validant, coût de stockage.
   - Briques open source retenues, une ligne chacune : nom, rôle, licence. Règle : MIT, Apache-2.0, BSD ou équivalent permissif, 0 GPL/AGPL. Ne cite une licence que si tu l'as lue (fichier LICENSE, lockfile ou dépendance déjà dans le dépôt) ; sinon écris « licence à vérifier ». Préfère ce qui est déjà dans `api/pyproject.toml` à toute nouvelle dépendance. Signale tout composant sous GPL/AGPL (exemple à examiner : serveur MusicBrainz auto-hébergé) comme point d'attention pour Papa, sans le trancher.
   - Découpage en features et en petites tâches par vague : chaque tâche = fichier réel, test de preuve (commande de l'ISA), dépendances, responsable (logique et tests : Forge ou Engineer ; interface : Aditi Sharma).
   - Section « Points d'attention » : (a) source des 100 000 œuvres (ISC-1) ; (b) licence de chaque source avant ingestion (ISC-12) — Deezer et radio.sn sont autorisés par décision datée de Papa, la licence n'est PAS vérifiée ; (c) couverture mbalax et wolof (ISC-13) : seuils par sous-population et jeu de données annoté nécessaires ; (d) mesure de coût de stockage (ISC-11) ; (e) ISC-5 : dépend du corpus annoté gelé.
   - Section « Décisions et données à fournir par Papa avant build » : liste claire, une ligne par point, sans rien inventer.
4. Commite ce seul fichier, auteur `Papa Diop <76528706+LordThiouk@users.noreply.github.com>`, message
   `plan(reference-catalog): plan Serena du 2026-12-25`.
5. Si le plan est réellement incohérent avec l'ISA, verdict `fail` et dis exactement ce qui manque.

## Interdits
- Serena ne code jamais : aucun fichier de code, de test, de migration, de workflow, ni `docs/`. Aucune édition de `ISA.md` (toute édition d'ISA passerait seulement par `ISATool.ts` : ici, aucune).
- Ne coche et ne décoche rien (0/14 reste 0/14). `phase: marking` reste tel quel. Jamais `phase: complete`.
- Aucun code concurrent : clean-room. N'invente aucune source de catalogue, aucune licence, aucun chiffre non mesuré.
- Ne touche pas à la segmentation (PR #100), `fr-01`, `tools/annotation-clips`, `tools/engine-bench`, `models.txt`.
- Ne lance ni build, ni verify, ni max, ni isa-pipeline. Pas de merge, pas de push (le harnais pousse), pas de réécriture d'historique.
- N'écris pas `fullrun-carry.json` : le workflow signe lui-même si ton verdict est `pass`.
- Aucun secret, jeton, adresse IP, URL de flux ou e-mail dans les sorties.

## /tmp/task_done.md (dernier acte, une seule écriture)
Première ligne exactement `{"status":"pass"}` ou `{"status":"fail"}`, puis le contrôle du point 1, un résumé de 15 lignes du plan
(architecture, briques et licences, features, points d'attention) et `git diff --stat 0597276`.
