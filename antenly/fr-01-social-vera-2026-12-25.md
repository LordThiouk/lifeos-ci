# Vera — audit de structure de l'ISA enfant fr-01-live-social-streams (plan, sans build)

Dépôt antenly, branche `isa/fr-01-social-streams-2026-12-25` (PR #105, brouillon). ISA : `MEMORY/WORK/2026-12-25-fr-01-live-social-streams/ISA.md`.
Sources de vérité, dans l'ordre : `docs/audit-coverage-2026-11-10.md` > `docs/PRD.md` > ISA. ISA parente :
`MEMORY/WORK/2026-11-02-fr-01-ingestion-live/ISA.md`. ISA liées : `2026-11-09-inventory-url-pool`, `2026-11-02-fr-07-epg`.

## Ta mission : Vera seule (audit de structure)
1. Garde-fous, sinon arrêt en `fail` : dépôt propre ; `git diff --name-only 555765b91 HEAD` ne liste que `MEMORY/WORK/2026-12-25-fr-01-live-social-streams/ISA.md`,
   `docs/isa-graph.md`, `docs/isa-graph.tsv` et, au plus, `MEMORY/WORK/2026-12-25-fr-01-live-social-streams/fullrun-carry.json`.
2. Lance `ISATool.ts verify`, `CheckCompleteness.ts` et `ISAGate.ts --json` (dans `../lifeos/LIFEOS/TOOLS/`) sur l'ISA. Sorties brutes.
3. Relis ISC-1 à ISC-19 et A1 à A6 : une seule affirmation, vérifiable, seuil clair, outil nommé, ancré dans l'objectif, prouvable en phase 1.
4. Contrôles précis :
   - la demande de Papa est-elle couverte en entier : son seul 8 kHz mono, même file NATS JetStream, nouvel identifiant de direct, bascule en
     10 s dans les deux sens, cinq états, couverture horaire, fin de direct, privé ou supprimé, délai borné, isolation, licences,
     aucune liste en dur, aucun secret ni cookie ?
   - contradictions avec fr-01 (états, ISC-10, ISC-12, ISC-17), fr-07 (ISC-13, ISC-14, ISC-18) et l'offre 20 du PRD ;
   - ISC-3 (120 s) reste-t-il compatible avec ISC-14 (60 résolutions par heure) ?
   - ISC-18 et ISC-19 : une preuve honnête est-elle possible en phase 1 sans cookie ni contournement ?
   - `docs/isa-graph.md` et `.tsv` : nœud, deux flèches `requires` et compteurs exacts.
5. Un défaut réel qui rend un critère invérifiable : verdict `fail`, dis exactement lequel. Une remarque mineure ou une décision déjà
   listée dans l'ISA (D1 à D5, seuils à ratifier) : signale-la sans bloquer.

## Interdits
- Ne coche et ne décoche rien (0/19 reste 0/19). `phase: marking` reste tel quel.
- Aucun fichier de code, de test, de migration, de workflow ni `docs/` modifié. Aucune édition de `ISA.md` : signale, ne fais pas.
- Ne tranche rien à la place de Papa (D1 à D5 et les seuils à ratifier). Aucun report en phase 2.
- N'invente aucune licence, aucune page de diffuseur, aucun chiffre. Clean-room : aucun code concurrent.
- Ne touche pas aux PR #100 et #103, à `models.txt`, `tools/annotation-clips`, `tools/engine-bench`, ni à l'ISA parente.
- Ne lance ni build, ni verify, ni max, ni isa-pipeline. Pas de merge, pas de push (le harnais pousse), pas de réécriture d'historique.
- N'écris pas `fullrun-carry.json` : le workflow signe lui-même si ton verdict est `pass`.
- Aucun secret, jeton, cookie, adresse IP, URL de flux ou e-mail dans les sorties.

## /tmp/task_done.md (dernier acte, une seule écriture)
Première ligne exactement `{"status":"pass"}` ou `{"status":"fail"}`, puis les sorties brutes du point 2, le tableau critère par critère
(ok ou défaut), la liste des décisions ouvertes pour Papa et les remarques mineures.
