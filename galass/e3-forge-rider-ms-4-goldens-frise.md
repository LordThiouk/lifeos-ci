# Forge Rider MS — regen 4 goldens frise (Papa option A, 01:11)

Dépôt `Galass_Rider`, branche **`feat/multistop-rider-close-2026-11-20`**.
ISA : `MEMORY/WORK/20261006-galass-rider-multistop/ISA.md` (lecture seule — **ne pas cocher** d’ISC).

Tip attendu : **`1123caf`** (ou descendant close-out F4-28). Carry OK — **pas de carry frais**.

Flutter **3.44.8 uniquement**.

## Périmètre STRICT — 4 PNG seulement

Régénérer **uniquement** :
1. `test/goldens/rider/course_en_cours_simple.png`
2. `test/goldens/rider/course_terminee.png`
3. `test/goldens/rider/course_en_cours_f427_2_arrets.png`
4. `test/goldens/rider/course_en_cours_f427_3_arrets.png`

Source tests : `test/goldens/rider/rider_ride_sheet_golden_test.dart`.

## Travail (ordre)

1. Installer Flutter **3.44.8** si absent. `flutter --version` doit afficher 3.44.8.
2. Sauvegarder hors tree : `rider_en_recherche.png` (même dossier) — ce fichier est dans le même test file mais **hors périmètre**.
3. `flutter test test/goldens/rider/rider_ride_sheet_golden_test.dart --update-goldens`
4. **Restaurer** immédiatement `rider_en_recherche.png` depuis tip (git checkout HEAD -- …) si modifié.
5. Vérifier `git status` : **seulement** les 4 PNG listés ci-dessus modifiés. Si un autre PNG bouge (surtout `rider_sos_panneau.png`) → **restaurer** et STOP + rapporter.
6. `flutter test test/goldens/rider/rider_ride_sheet_golden_test.dart` → les 4 cibles VERT ; `rider_en_recherche` VERT (baseline inchangée).
7. Commit auteur `Papa Diop <76528706+LordThiouk@users.noreply.github.com>` message :
   `test(goldens): regen 4 frise Flutter 3.44.8 (simple/terminee/f427 2+3)`
8. Écrire `/tmp/task_done.md` + `.fullrun/e3-forge-rider-ms-4-goldens-frise_DONE.md` (PASS, tip, liste 4 SHA PNG). **STOP**.

## Interdit

- Tout autre golden (SOS, recherche, home, rating, …)
- Modification `lib/` · Artemis · merge · main · F4-30 · SOS v1 · ISATool tick · carry Serena
- Flutter ≠ 3.44.8

## Anti-claims

Un job. Quatre PNG. SOS panneau ne bouge pas.
