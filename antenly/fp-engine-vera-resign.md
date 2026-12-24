# Vera — re-signature du plan du moteur d'empreintes (décisions Papa du 2026-12-24)

Dépôt antenly, branche `isa/fp-engine-2026-12-21` (PR #101, brouillon). ISA : `MEMORY/WORK/2026-11-02-fingerprint-engine/ISA.md`.
Tête attendue : `069d8883625e460e5250862f73ee0ca3866e15f0`.

## Contexte
Le 2026-12-24, sur décision de Papa, trois points du plan ont changé : ISC-12 (second moteur CQT et union) est reportée en phase 2
(`[scope:phase-2 — …]`), le libellé d'ISC-4 passe à 200 requêtes, et ISC-18 retient 6 paires par pic. L'empreinte du plan a donc
changé : les signatures de Vera et Serena du 2026-12-21 ne valent plus. Le moteur est déjà construit et mesuré (22/23 cochées).

## Ta mission : Vera seule (audit de structure)
1. Garde-fous : si la tête n'est pas `069d8883` ou si le dépôt n'est pas propre, arrête-toi en `fail`.
2. Lance `bun ../lifeos/LIFEOS/TOOLS/ISATool.ts verify <ISA>`, `bun ../lifeos/LIFEOS/TOOLS/CheckCompleteness.ts <ISA>` et
   `bun ../lifeos/LIFEOS/TOOLS/ISAGate.ts <ISA> --json`. Attendu : provenance ok, `status: pass`, `blocks: false`.
3. Relis chaque critère ISC-1 à ISC-23 et A1 à A4 : vérifiable, seuil clair, outil nommé, ancré dans l'objectif. Contrôle surtout
   ISC-4, ISC-12, ISC-18, ISC-23 et leur cohérence avec la section Decisions.
4. Un défaut réel qui rend un critère invérifiable : verdict `fail` et dis exactement lequel. Une remarque mineure (exemple :
   l'outil d'ISC-23 encore noté « à définir au build ») : signale-la, sans bloquer.

## Interdits
- Ne coche et ne décoche rien (22/23 : seule ISC-12 ouverte ; A1 à A4 restent ouverts, ils seront traités plus tard).
- `phase: marking` reste tel quel. Jamais `phase: complete`.
- Aucun fichier de code, de test, de workflow ni `docs/` modifié. Aucune édition de `ISA.md`.
- Ne rouvre aucune décision de Papa et ne tranche rien à sa place.
- Ne lance ni build, ni verify, ni max, ni isa-pipeline. Pas de merge, pas de push (le harnais pousse), pas de réécriture d'historique.
- N'écris pas `fullrun-carry.json` : le workflow signe lui-même si ton verdict est `pass`.
- Aucun secret, jeton, adresse IP ou e-mail dans les sorties.

## /tmp/task_done.md (dernier acte, une seule écriture)
Première ligne exactement `{"status":"pass"}` ou `{"status":"fail"}`, puis les sorties brutes du point 2, le tableau critère par
critère (ok ou défaut) et les remarques mineures.
