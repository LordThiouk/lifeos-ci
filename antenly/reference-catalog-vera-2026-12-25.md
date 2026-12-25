# Vera — audit de structure de l'ISA « catalogue de référence » (plan, sans build)

Dépôt antenly, branche `isa/reference-catalog-2026-12-25` (PR #103, brouillon). ISA : `MEMORY/WORK/2026-11-02-reference-catalog/ISA.md`.
Tête attendue : `0597276731a6d4f7aeee3084e92fab39e8be1bdb` (branche issue de `main` be72143e).
Sources de vérité, dans l'ordre : `docs/audit-coverage-2026-11-10.md` > `docs/PRD.md` > ISA.

## Contexte
ISA n° 7 du MVP, 0/14, phase `marking`. Prérequis satisfaits : `fingerprint-engine` et `capture-corpus-24h` (complete).
La PR #100 (`fr-04-segmentation`) est indépendante : ne touche à rien de la segmentation.

## Ta mission : Vera seule (audit de structure)
1. Garde-fous, sinon arrêt en `fail` : la tête est `0597276`, le dépôt est propre, la branche ne diffère de `main` que par un commit vide.
2. Lance `bun ../lifeos/LIFEOS/TOOLS/ISATool.ts verify <ISA>`, `bun ../lifeos/LIFEOS/TOOLS/CheckCompleteness.ts <ISA>` et
   `bun ../lifeos/LIFEOS/TOOLS/ISAGate.ts <ISA> --json`. Recopie les sorties brutes.
3. Relis ISC-1 à ISC-14 et A1 à A5 : vérifiable, seuil clair, outil nommé, ancré dans l'objectif, cohérent avec Decisions et Constraints.
4. Contrôles précis :
   - ISC-12 (sources) : la décision du 2026-11-18 (Deezer, radio.sn) n'est PAS une vérification de licence ; vérifie que l'ISA le dit sans ambiguïté.
   - ISC-13 : les sous-populations (mbalax, wolof) ont-elles chacune un seuil écrit ? Si non, c'est un point à faire trancher par Papa, pas à inventer.
   - ISC-1 (100 000 œuvres) et ISC-5 (95 %) : dépendent-ils d'un jeu de données externe ou d'une décision de Papa ? Liste-les.
   - Règle produit : briques open source éprouvées sous licences permissives (MIT, Apache-2.0, BSD), 0 GPL/AGPL, clean-room (0 code concurrent). Vérifie que l'ISA n'impose aucune brique contraire (exemple : MusicBrainz auto-hébergé est dans la décision 2 ; note si un composant sous GPL est impliqué).
5. Un défaut réel qui rend un critère invérifiable : verdict `fail`, dis exactement lequel. Une remarque mineure ou une décision ouverte : signale-la sans bloquer.

## Interdits
- Aucune édition de `ISA.md` (si une édition devenait nécessaire, elle passerait seulement par `ISATool.ts` : ici, signale-la sans la faire).
- Ne coche et ne décoche rien (0/14 reste 0/14). `phase: marking` reste tel quel. Jamais `phase: complete`.
- Aucun fichier de code, de test, de workflow ni `docs/` modifié.
- Ne rouvre aucune décision de Papa et ne tranche rien à sa place. N'invente aucune source de catalogue ni aucune licence.
- Ne lance ni build, ni verify, ni max, ni isa-pipeline. Pas de merge, pas de push (le harnais pousse), pas de réécriture d'historique.
- N'écris pas `fullrun-carry.json` : le workflow signe lui-même si ton verdict est `pass`.
- Aucun secret, jeton, adresse IP, URL de flux ou e-mail dans les sorties.

## /tmp/task_done.md (dernier acte, une seule écriture)
Première ligne exactement `{"status":"pass"}` ou `{"status":"fail"}`, puis les sorties brutes du point 2, le tableau critère par
critère (ok ou défaut), la liste des décisions ouvertes pour Papa et les remarques mineures.
