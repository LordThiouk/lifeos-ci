# FullRun Build — Driver lot bugs → tests (Papa 30/11)

Dépôt `Galass_Driver`, branche **`fix/lot-bugs-tests-20261130`** (déjà poussée depuis `integration/driver-ms-lot-20261129`).
ISA (lecture seule) : `MEMORY/WORK/2026-11-22-galass-driver-lot-client/ISA.md`.
Liste bugs SSoT : `Galass_backend/docs/BUGS.md` (extra_repos).

Flutter **3.44.8**. Pas de `flutter build` / `flutter run` / `./gradlew`. Pas `.fullrun` dans les commits.
Auteur commits : `Papa Diop <76528706+LordThiouk@users.noreply.github.com>`.

## Décision Papa (30/11) — méthode

Ne plus reproduire à la main sur téléphone. Pour chaque bug : un test automatique du **bon** comportement.
- Test **VERT** sans toucher au code → bug **OBSOLÈTE**, couvert par le test.
- Test **ROUGE** → correctif minimal (rouge avant, vert après) → bug **CORRIGÉ**.
- Impossible sans appareil réel → **BLOQUÉ APPAREIL** (1 ligne pourquoi).

## Bugs (un test par ISC)

1. **ISC-80 (D-1)** — après redémarrage d'app **simulé** (état sauvegardé puis relu au démarrage), un chauffeur hors ligne reste hors ligne. Fichier attendu : `test/data/services/foreground_location_boot_test.dart` (étendre si besoin).
2. **ISC-81 (D-9)** — compte à rebours offre = durée serveur `offer_timeout` (**45 s** défaut), pas une valeur codée en dur. Fichier : `test/presentation/dispatch/offer_countdown_test.dart`.
3. **ISC-82 + ISC-82.1 (D-12)** — une offre n'ouvre qu'**une** surface d'acceptation (jamais CallKit/notif **et** modal ensemble), même si notif + événement temps réel arrivent tous les deux. Fichier : `test/presentation/dispatch/single_offer_surface_test.dart`.

## Étapes obligatoires

1. Pour chaque ISC : écrire/étendre le test → `flutter test <fichier>` → noter ROUGE/VERT (sortie brute). Si ROUGE : fix minimal → rejouer → VERT.
2. `flutter analyze` puis `flutter test` **suite complète** : rien d'autre ne doit casser.
3. Mettre à jour les lignes D-1 / D-9 run7 / D-12 run7 dans `docs/BUGS.md` du dépôt cible **ou** (si absent) créer `docs/BUGS.md` avec ces lignes + statut CORRIGÉ/OBSOLÈTE + nom du test + SHA. Si `Galass_backend/docs/BUGS.md` est accessible en écriture via extra, y reporter les mêmes statuts.
4. Preuves : `MEMORY/WORK/2026-11-22-galass-driver-lot-client/_ephemeral/EV-lotbugs-20261130/` — un fichier par ISC (commande, sortie, verdict).
5. `gitleaks` local → push branche → ouvrir PR vers `integration/driver-ms-lot-20261129` (ne pas merger).

## Interdits

- **Ne coche AUCUNE case ISA** et **ne modifie pas l'ISA** (ticks/reformulation = lifeos-ci ensuite).
- Pas de push `main`, pas de merge, pas de force-push/reset/revert, pas de branche supprimée.
- Ne change pas le comportement hors ces bugs. Ne supprime aucun test existant.
- Aucun secret / host / token dans fichiers, logs, PR.

## Livrable

Rapport dans `/tmp/task_done.md` : tableau ISC / bug / test / avant / après / verdict / preuve ; SHA ; lien PR ; analyze + suite test ; dernière ligne exacte :
`LOT-BUGS-DRIVER RESULT: <n> corrigés, <m> obsolètes, <k> bloqués / 3`
