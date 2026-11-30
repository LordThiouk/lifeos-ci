# E (backend) — backend lot : tick ISC-1 + suppression du doublon ISC-85 (ISATool)

Dépôt `Galass_backend`, branche **`integration/ms-lot-20261129`** (tip ≥ `3d17552c9`).
ISA : `MEMORY/WORK/2026-11-22-galass-lot-client/ISA.md`.

## Scope strict (décisions Papa 30/11 20:43)
A. Cocher **uniquement** ISC-1 (`- [ ] ISC-1: Anti: aucun secret …`).
B. Supprimer le **doublon ISC-85 ouvert** en fin de fichier (la ligne `- [ ] ISC-85: La photo de profil Rider …`, vers la ligne 1085). **Conserver** la ligne `- [x] ISC-85` (vers la ligne 282). Ne pas toucher d'autre ligne.
Aucune autre case. Ne PAS toucher ISC-2, 4, 6, 50, Bridge-*.

## Preuve ISC-1 (miroir, recalculée par toi)
1. Backend : `gitleaks git --log-opts="origin/main..HEAD" --redact --no-banner .` → attendu « no leaks found ». Si gitleaks est absent, `npx` indisponible → utiliser un `git grep -nE "(AIza[0-9A-Za-z_-]{35}|-----BEGIN [A-Z ]*PRIVATE KEY-----)"` sur `git diff origin/main..HEAD` et le dire. Une fuite backend → STOP, pas de tick.
2. Rider et Driver : mesurés par l'opérateur le 30/11 : 13 alertes (Rider, commit `462d48f`) et 11 (Driver, commit `7ebdffb`), toutes dans ces deux commits : clés Google API de config Firebase (`google-services.json`, `AppDelegate`, `firebase_options.dart`, `Podfile.lock`, `SECURE_CREDENTIALS_SETUP.md` côté Rider). **Acceptées par Papa le 30/11 à 20:43** (clés client Firebase, pas des secrets serveur). Écrire cette décision dans l'evidence, mot pour mot, avec les deux SHA.

## Ordre
1. `git rev-parse HEAD` ; `git merge-base --is-ancestor fd03ac237 HEAD`.
2. **ISATool `verify`** (l'`isa_stamp` a changé au dernier wip) ; `provenance-mismatch` → **un** `adopt` puis re-verify ; sinon STOP.
3. `ISATool append --section "Decisions" --text "2026-11-30 20:43 — Papa : clés Firebase client acceptées (ISC-1, commits Rider 462d48f / Driver 7ebdffb) ; doublon ISC-85 ouvert supprimé ; ISC-6 en attente ; ISC-50 Driver : signature humaine de Papa."`
4. **ISATool tick** ISC-1 (evidence : étape Preuve ci-dessus + SHA HEAD pour `[@sha]`).
5. **ISATool replace** : `--old` = la ligne exacte `- [ ] ISC-85: …` du doublon (la copier du fichier, elle est unique), `--new ""`. Si `replace` refuse une chaîne vide, remplacer par `<!-- ISC-85 doublon supprimé (Papa 30/11) -->`.
6. Vérifier : exactement **1** case `[ ]`→`[x]` (ISC-1) ; `grep -c "ISC-85:"` des lignes de claim = 1 (`[x]`) ; `progress:` recalculé.
7. Commit `chore(isa): E tick ISC-1 + doublon ISC-85 supprimé — backend lot`. **git push**. **STOP**.

## Anti
Pas de secret dans l'evidence (ne jamais recopier une clé). Pas main/merge/force/reset/revert. Timeout/quota → STOP sans retenter.

## Après
`/tmp/task_done.md` : SHA HEAD, résultat gitleaks backend, verify OK, ID coché, doublon retiré, progress avant/après.
