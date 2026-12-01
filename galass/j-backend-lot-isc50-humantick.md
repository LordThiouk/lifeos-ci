# J (Backend) — Backend lot : signer ISC-50 avec `human-tick` (confirmation Papa 01/12)

Dépôt `Galass_backend`, branche **`integration/ms-lot-20261129`**.
ISA : `MEMORY/WORK/2026-11-22-galass-lot-client/ISA.md`.

## Contexte (ne pas réinterpréter, seulement exécuter)
La ligne `- [ ] ISC-50: …` (ligne ~242) ne porte pas encore de tag `[scope:human]`. Papa a déjà signé la même claim ISC-50 dans l'ISA **Rider lot** le 2026-11-30 (`human-tick`, preuve : capture de référence IMG_6301 iPhone, écran `sms_verification_screen.dart` identique Rider/Driver) et dans l'ISA **Driver lot** le 2026-12-01 (même preuve, même job pattern). Le 2026-12-01, Papa a reconfirmé en relisant cette même capture IMG_6301 : « même écran pour Rider et Driver, c'est ce bug à résoudre ». Ce job applique la **même signature humaine**, côté backend lot (parent), pour la même claim — c'est le dernier ISC ouvert de ce lot (56/57 → 57/57 visé).

## Scope strict — ISATool uniquement, AUCUN code
1. `ISATool verify` sur l'ISA ; si `provenance-mismatch`, un seul `adopt` puis re-verify ; sinon STOP.
2. La ligne ISC-50 n'a pas de tag `[scope:human]` : d'abord `ISATool replace --old "[app: Rider+Driver · classe: nouvelle fonctionnalité · preuve: captures émulateur + ligne Decisions]" --new "[app: Rider+Driver · classe: nouvelle fonctionnalité · preuve: captures émulateur + ligne Decisions] [scope:human — captures avant absentes, écran identifié sur capture actuelle]"` (vérifier `grep -c` de la chaîne `--old` = 1 avant, sinon STOP — ne pas deviner une autre formulation).
3. `ISATool human-tick MEMORY/WORK/2026-11-22-galass-lot-client/ISA.md --isc ISC-50 --by "Papa Diop" --evidence "écran lib/presentation/screens/auth/sms_verification_page/sms_verification_screen.dart identifié, identique Rider/Driver, capture de référence IMG_6301 (iPhone), reconfirmée par Papa le 2026-12-01"`
   (la clé `ISA_STAMP_KEY` est dans l'environnement CI ; si absente/invalide, exit code 3 — STOP, ne rien contourner.)
4. `ISATool human-verify MEMORY/WORK/2026-11-22-galass-lot-client/ISA.md --isc ISC-50` → doit être ✅. Sinon STOP, ne rien committer.
5. `ISATool verify` à nouveau (post).
6. Vérifier `git diff` : uniquement la ligne ISC-50 (tag + passage à `[x]`) + l'ajout de la ligne `## Verification` signée + frontmatter `progress:` passé à 57/57. Aucune autre ligne touchée (en particulier ISC-51/ISC-52 inchangées, déjà `[x]`).
7. Commit `chore(isa): J human-tick ISC-50 (Papa 01/12, IMG_6301) — backend lot`. **git push**. **STOP**.

## Anti
Pas de secret affiché (ne jamais imprimer `ISA_STAMP_KEY`). Pas de code. Pas de main/merge/force/reset/revert. Timeout/quota → STOP.

## Après
`/tmp/task_done.md` : SHA HEAD, sortie de `human-verify` (✅ ou ❌), `progress:` avant/après.
