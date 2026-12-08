# D1 — cocher A3 (annotation-tool / PR #52)

Branche : `isa/annotation-close-2026-11-26` (tête attendue `e85fa21`).
ISA : `MEMORY/WORK/2026-11-02-annotation-tool/ISA.md`.
Timeout raisonnable. **Sans paramètre model.**

## Interdit
- Aucune fusion, aucune fermeture de PR, aucun push sur `main`/`master`, aucun force-push.
- Ne touche **pas** #53 / fr-01 / autres ISA.
- N'ajoute **aucun** prompt dans la PR. N'affiche jamais `ISA_STAMP_KEY` ni clé hex.

## Mission (ISATool seulement)
1. Vérifie `HEAD == e85fa21…` au départ (fetch).
2. Via `bun LIFEOS/TOOLS/ISATool.ts` **uniquement** (pas d'édition manuelle des cases) :
   - Écrire une **décision datée** (8/12/2026, Dakar) : **A3 est tenue** par le recensement complet des 750 segments figés (`review-750-frozen`) ; preuve V2 points **a à d** confirmés.
   - **Cocher A3**.
3. `#52` a déjà `phase: complete` alors que A3 était ouverte. Après la coche, **relire** l'ISA. Laisser la phase **cohérente avec les cases comptées**. Ne **pas** déclarer `complete` si une case **comptée** reste ouverte. Si ISC-6/ISC-10 sont DROPPED / hors dénominateur, ne pas les « ouvrir » à nouveau.
4. Si `prompts/annot-close.md` est encore présent : **le retirer** (commit séparé ou même commit propre) avant tout autre livrable. Aucun autre prompt ajouté.

## Preuves / push
- `gitleaks` clean avant push.
- Push **uniquement** sur `isa/annotation-close-2026-11-26`.
- Dans la sortie du job : SHA tête finale, fichiers changés, extrait frontmatter (`phase`, `progress`) + case A3 + décision datée.

Ne lance pas antenly-ci (le coordinateur s'en charge).
