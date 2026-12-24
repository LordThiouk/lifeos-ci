# Serena — re-signature du plan du moteur d'empreintes (décisions Papa du 2026-12-24)

Dépôt antenly, branche `isa/fp-engine-2026-12-21` (PR #101, brouillon). ISA : `MEMORY/WORK/2026-11-02-fingerprint-engine/ISA.md`.
À lancer seulement après la signature de Vera.

## Contexte
Le 2026-12-24, sur décision de Papa, trois points du plan ont changé : ISC-12 (second moteur CQT et union) est reportée en phase 2
(`[scope:phase-2 — …]`), le libellé d'ISC-4 passe à 200 requêtes, et ISC-18 retient 6 paires par pic. L'empreinte du plan a donc
changé : les signatures de Vera et Serena du 2026-12-21 ne valent plus. Le moteur est déjà construit et mesuré (22/23 cochées).

## Ta mission : Serena seule (plan)
1. Garde-fous, sinon arrêt en `fail` : dépôt propre ; `git diff --name-only 069d8883 HEAD` ne liste que
   `MEMORY/WORK/2026-11-02-fingerprint-engine/fullrun-carry.json` ; dans ce fichier, les étapes 1 et 2 sont `pass` avec un
   `scope_fp` qui commence par `1f91e0bfe1a2b725`.
2. Relis `PLAN-SERENA-2026-12-21.md` (même dossier que l'ISA) face à l'ISA actuelle et au code de `engine/crates/`.
3. Ajoute **à la fin** de ce fichier une section `## Mise à jour du 2026-12-24`, 25 lignes au plus, sans toucher au texte existant :
   ISC-12 et la phase P4 côté CQT en phase 2 ; ISC-4 à 200 requêtes ; 6 paires par pic pour ISC-18 ; ISC-23 mesurée hors dépôt ;
   ce que le code livre réellement pour P0 à P3 ; aucun nouveau travail de build. Seulement des faits lus dans l'ISA ou le code.
4. Commite ce seul fichier, auteur `Papa Diop <76528706+LordThiouk@users.noreply.github.com>`, message
   `plan(fp-engine): mise à jour après les décisions du 2026-12-24`.
5. Si le plan est réellement incohérent avec l'ISA, verdict `fail` et dis exactement ce qui manque.

## Interdits
- Ne coche et ne décoche rien (22/23 : seule ISC-12 ouverte ; A1 à A4 restent ouverts, ils seront traités plus tard).
- `phase: marking` reste tel quel. Jamais `phase: complete`.
- Aucun fichier de code, de test, de workflow ni `docs/` modifié. Aucune édition de `ISA.md`.
- Ne rouvre aucune décision de Papa et ne tranche rien à sa place.
- Ne lance ni build, ni verify, ni max, ni isa-pipeline. Pas de merge, pas de push (le harnais pousse), pas de réécriture d'historique.
- N'écris pas `fullrun-carry.json` : le workflow signe lui-même si ton verdict est `pass`.
- Aucun secret, jeton, adresse IP ou e-mail dans les sorties.

## /tmp/task_done.md (dernier acte, une seule écriture)
Première ligne exactement `{"status":"pass"}` ou `{"status":"fail"}`, puis le contrôle du point 1, la section ajoutée et
`git diff --stat 069d8883`.
