# Driver lot — ISC-23 : ancrage de la preuve device réelle (capture iOS Papa)

## Contexte (déjà vérifié et autorisé par Papa — n'en rediscute pas, n'explore rien)
Sur `integration/driver-ms-lot-20261129`, ISA `MEMORY/WORK/2026-11-22-galass-driver-lot-client/ISA.md`,
ISC-23 est déjà `[x]` (preuve `flutter test` existante, inchangée). Le verify code-review a
relevé qu'il manquait la preuve "capture appareil" (Android « Toujours autoriser » / iOS
Always) exigée par le critère. Papa a fourni cette capture sur son iPhone réel ; elle est déjà
committée sur cette branche (commit `596e51a6`) :
`test/artifacts/isc23/isc-23-always-location-ios-papa.png`.

Ce fichier existe déjà sur la branche — ne le recrée pas, ne le modifie pas, ne le déplace pas.

## Tâche — EXACTEMENT cette étape, rien d'autre

1. D'abord, vérifie que la ligne n'existe pas déjà dans la section `## Decisions` de l'ISA
   (`grep -F "preuve humaine Papa, appareil réel iOS, 2026-12-02 18:21"
   MEMORY/WORK/2026-11-22-galass-driver-lot-client/ISA.md`). Si elle existe déjà, n'ajoute
   rien de plus (idempotent) : passe directement à l'étape "Rapport" avec `{"status":"pass"}`
   et la mention "déjà présente, rien ajouté".

2. Sinon, une seule commande, exécutée une seule fois :
   ```
   bun ~/.claude/LIFEOS/TOOLS/ISATool.ts append \
     MEMORY/WORK/2026-11-22-galass-driver-lot-client/ISA.md \
     --section Decisions \
     --text "- **2026-12-02 — ISC-23 preuve device réelle (always-location iOS) — Papa Diop** — Capture écran ajoutée (\`test/artifacts/isc23/isc-23-always-location-ios-papa.png\`) : bandeau « Autoriser la localisation en permanence / Choisis « Toujours autoriser » » affiché en ligne sur l'accueil Driver, sur appareil réel. Preuve humaine Papa, appareil réel iOS, 2026-12-02 18:21. Aucune autre ISC touchée."
   ```
   N'exécute cette commande qu'UNE SEULE fois, même en cas de lenteur ou de doute : si tu
   l'as déjà lancée dans cette session, ne la relance pas.

3. Commit sur `integration/driver-ms-lot-20261129` (message citant ISC-23). Ne pousse rien
   sur main. Ne merge rien.

4. Écris `/tmp/task_done.md` (1re ligne `{"status":"pass"}`, puis le SHA du commit produit)
   et arrête-toi immédiatement.

## Interdit
- N'explore rien, ne clone/lis aucun autre dépôt, ne lance aucun test, aucune commande
  `flutter`/`gradle`.
- Ne touche à AUCUNE autre case de l'ISA (ni ISC-23.1, ni ISC-21.4, ni aucune autre).
- Ne modifie pas la section `## Verification` ni la section `## Claims` : uniquement
  `## Decisions`, via la commande `append` ci-dessus.
- N'utilise pas d'autre outil qu'`ISATool.ts` pour écrire l'ISA (jamais d'édition manuelle).
- Ne crée, ne modifie, ne déplace aucun fichier image.
- N'exécute pas la commande `append` plus d'une fois (vérifie d'abord selon l'étape 1).

## Rapport attendu
- Confirmation de la ligne Decisions ajoutée (ou "déjà présente").
- SHA du commit produit sur Galass_Driver.
