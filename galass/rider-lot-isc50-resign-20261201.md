# Re-signature human-tick ISC-50 — Rider lot (Papa Diop, 2026-12-01)

Objectif unique : re-signer la claim `[scope:human]` `ISC-50` dans `MEMORY/WORK/2026-11-22-galass-rider-lot-client/ISA.md` sur la branche `integration/rider-ms-lot-20261129`, car sa signature humaine du 30/11 a été invalidée par le changement d'intitulé au commit `d293b920`.

Règles strictes :
- Ne touche à AUCUN fichier de code Dart, AUCUN autre ISA, AUCUN `fullrun-carry.json`.
- Modifie uniquement `MEMORY/WORK/2026-11-22-galass-rider-lot-client/ISA.md` via `ISATool.ts` (avec la clé `ISA_STAMP_KEY` présente dans l'environnement).

Étapes exactes :
1. Trouve le chemin de `LIFEOS/TOOLS/ISATool.ts` dans le clone `lifeos` de référence du runner.
2. Vérifie que `ISC-50` est actuellement `[x]` dans `MEMORY/WORK/2026-11-22-galass-rider-lot-client/ISA.md`. Comme `ISATool.ts human-tick` refuse une case déjà cochée, décoche d'abord `ISC-50` avec :
   ```bash
   bun run "$LIFEOS/LIFEOS/TOOLS/ISATool.ts" untick \
     --isa MEMORY/WORK/2026-11-22-galass-rider-lot-client/ISA.md \
     --isc ISC-50 \
     --reason "Re-signature human-tick demandée par Papa Diop le 2026-12-01 (signature 30/11 invalidée après changement intitulé d293b920)"
   ```
3. Re-signe immédiatement `ISC-50` avec la commande exacte de Papa :
   ```bash
   bun run "$LIFEOS/LIFEOS/TOOLS/ISATool.ts" human-tick \
     --isa MEMORY/WORK/2026-11-22-galass-rider-lot-client/ISA.md \
     --isc ISC-50 \
     --evidence "écran lib/presentation/screens/auth/sms_verification_page/sms_verification_screen.dart identifié, identique Rider/Driver, capture de référence IMG_6301 (iPhone), reconfirmée par Papa le 2026-12-01" \
     --by "Papa Diop"
   ```
4. Vérifie les deux contrôles :
   ```bash
   bun run "$LIFEOS/LIFEOS/TOOLS/ISATool.ts" verify MEMORY/WORK/2026-11-22-galass-rider-lot-client/ISA.md
   bun run "$LIFEOS/LIFEOS/TOOLS/ISATool.ts" human-verify --isa MEMORY/WORK/2026-11-22-galass-rider-lot-client/ISA.md --isc ISC-50
   ```
   Les deux doivent retourner `✅` (exit 0).
5. Commite uniquement `MEMORY/WORK/2026-11-22-galass-rider-lot-client/ISA.md` avec le message `chore(isa): re-sign human-tick ISC-50 (Papa 01/12, IMG_6301) — rider lot`. Ne pousse pas toi-même si le runner s'en charge (sinon laisse la porte push du workflow pousser).
6. Rends un compte rendu court avec la sortie exacte de `verify` et `human-verify` et le SHA du commit.
