# I (Driver) — Driver lot : signer ISC-50 avec `human-tick` (confirmation Papa 01/12)

Dépôt `Galass_Driver`, branche **`integration/driver-ms-lot-20261129`**.
ISA : `MEMORY/WORK/2026-11-22-galass-driver-lot-client/ISA.md`.

## Contexte (ne pas réinterpréter, seulement exécuter)
La ligne `- [ ] ISC-50: …` porte déjà le tag `[scope:human — captures avant absentes, écran identifié sur capture actuelle]` (posé par un job précédent). Papa a déjà signé la même claim ISC-50 dans l'ISA **Rider lot** le 2026-11-30 (`human-tick`, preuve : capture de référence IMG_6301 iPhone, écran `sms_verification_screen.dart` identique Rider/Driver). Le 2026-12-01, Papa a reconfirmé en relisant cette même capture IMG_6301 : « même écran pour Rider et Driver, c'est ce bug à résoudre ». Ce job reproduit la **même signature humaine**, côté Driver, pour la même claim.
Rappel : `ISC-52` (masquage Driver) est déjà `[x]` — ce job ne touche QUE ISC-50.

## Scope strict — ISATool uniquement, AUCUN code
1. `ISATool verify` sur l'ISA ; si `provenance-mismatch`, un seul `adopt` puis re-verify ; sinon STOP.
2. `ISATool human-tick MEMORY/WORK/2026-11-22-galass-driver-lot-client/ISA.md --isc ISC-50 --by "Papa Diop" --evidence "écran lib/presentation/screens/auth/sms_verification_page/sms_verification_screen.dart identifié, identique Rider/Driver, capture de référence IMG_6301 (iPhone), reconfirmée par Papa le 2026-12-01"`
   (la clé `ISA_STAMP_KEY` est dans l'environnement CI ; si absente/invalide, le tool sort en code 3 — STOP, ne rien contourner.)
3. `ISATool human-verify MEMORY/WORK/2026-11-22-galass-driver-lot-client/ISA.md --isc ISC-50` → doit être ✅. Sinon STOP, ne rien committer.
4. `ISATool verify` à nouveau (post).
5. Vérifier `git diff` : uniquement la ligne ISC-50 passée à `[x]` + l'ajout de la ligne `## Verification` signée (`HUMAIN — … [human-sig:hmac-sha256:…]`) + frontmatter `progress:` passé à 27/27 si applicable. Aucune autre ligne touchée.
6. Commit `chore(isa): I human-tick ISC-50 (Papa 01/12, IMG_6301) — driver lot`. **git push**. **STOP**.

## Anti
Pas de secret affiché (ne jamais imprimer `ISA_STAMP_KEY`). Pas de code. Pas de main/merge/force/reset/revert. Timeout/quota → STOP.

## Après
`/tmp/task_done.md` : SHA HEAD, sortie de `human-verify` (✅ ou ❌), `progress:` avant/après.
