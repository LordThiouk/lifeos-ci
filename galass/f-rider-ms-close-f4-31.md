# F (Rider MS) — fermer ISC-F4-31 sur décision de Papa (30/11 21:53) — ISATool uniquement

Dépôt `Galass_Rider`, branche **`integration/rider-ms-lot-20261129`** (pointe ≥ `64408d234`).
ISA : `MEMORY/WORK/20261006-galass-rider-multistop/ISA.md`, ligne `- [ ] ISC-F4-31 (2026-11-23, leg Vera) : la planche couvre `RIDE_ACTIVE` … course_active_avant_prise_en_charge.png …`.
Plan (lecture seule) : `Galass_backend`, branche `docs/isa-plan-nix-20261130`, `docs/ISA_PLAN_NIX_20261130.md`, section « MISE À JOUR 30/11 21:55 ».

## Décision Papa (30/11 21:53)
Pas de nouveau golden. Le golden existant `test/goldens/rider/course_en_cours_simple.png` vaut aussi pour `RIDE_ACTIVE`. Raison (code) : `RIDE_ACTIVE` et `RIDE_RUNNING` utilisent le même écran (`ride_details_bottom_sheet_widget.dart`, `ride_info_card.dart`, `ride_itinerary_timeline.dart`). `RIDE_ACTIVE` n'ajoute que la ligne d'arrivée du chauffeur (ETA). Le code de sécurité n'est jamais affiché (ISC-F4-16). Le SOS est le même dans les deux états (`rider_sos_sheet_golden_test.dart` utilise `RIDE_ACTIVE`).

## Scope strict
Fermer **uniquement** ISC-F4-31 (même ID). **Ne pas toucher la note F4-28** (elle attend Papa) ni aucune autre case.

## Ordre obligatoire
1. `git rev-parse HEAD` ; `git merge-base --is-ancestor 64408d234 HEAD`. Sinon STOP.
2. `flutter test test/goldens` : tout doit être PASS, **sans `--update-goldens`** et sans toucher aucun PNG. Un rouge → STOP, aucun tick. `git status` doit rester propre (aucun PNG modifié).
3. **ISATool `verify`**. Si `provenance-mismatch` : **un seul** `adopt`, puis re-verify ; sinon STOP.
4. Avant toute modification : noter la liste des ID de claims (`grep -oE '^- \[.\] \*{0,2}[A-Za-z]+[A-Za-z0-9.-]*'` ou équivalent) et les comptes `[x]` / `[ ]`.
5. **ISATool `replace`** de la ligne ISC-F4-31 : copier l'ancienne ligne **exacte** depuis le fichier (vérifier 1 seule occurrence, `grep -c 'ISC-F4-31 (2026-11-23'` = 1). Nouvelle ligne : même début `- [ ] ISC-F4-31 (2026-11-23, leg Vera) : la planche couvre `RIDE_ACTIVE` …` et nouvelle preuve : « RIDE_ACTIVE couvert par le golden course_en_cours_simple.png (même écran que RIDE_RUNNING ; seule différence : ligne ETA chauffeur ; code de sécurité jamais affiché, ISC-F4-16 ; SOS présent, rider_sos_sheet_golden_test) — décision Papa 30/11 21:53, pas de nouveau golden ». **Garder le même ID.**
6. **ISATool tick** ISC-F4-31. Evidence = résultat `flutter test` N/N + « décision Papa 30/11 21:53 » + `[@sha HEAD]`.
7. **ISATool append** `--section "Decisions" --text "2026-11-30 21:53 — Papa : F4-31 fermée par le golden course_en_cours_simple (même écran ACTIVE/RUNNING)"`.
8. Contrôle : liste des ID **identique** avant et après ; **exactement 1** case `[ ]`→`[x]` ; `progress:` recalculé par l'outil. Sinon STOP, ne pas pousser.
9. Commit `chore(isa): F4-31 fermée par golden course en cours — rider MS`. **git push**. **STOP**.

## Interdits
Pas de `flutter build` ni `flutter run`. Pas de push sur `main`, merge, force-push, reset, revert, suppression de branche. Ne rien afficher de secret, token ou adresse serveur. Timeout ou quota → **STOP sans retenter**.

## Rapport (`/tmp/task_done.md`)
SHA HEAD ; résultat `flutter test` ; verify OK ; la ligne ISC-F4-31 avant et après ; comptes `[x]` / `[ ]` avant et après ; lien du run. Sépare **PROUVÉ** (sorties d'outils) et **INTERPRÉTÉ** (décision de Papa, raisonnement sur le code).
