# Revue de confirmation pré-merge — LECTURE SEULE — Galass_Driver PR #24

Dépôt `LordThiouk/Galass_Driver`, branche `fix/client-feedback-2026-12-17`, HEAD attendu `84f49682fc00a3d0756b23fbc9e7af2732f90bc3`.
Ne modifie aucun fichier du dépôt, aucun commit, aucun push, aucun commentaire. N'invente aucun résultat. Sois rapide (objectif ~6 min).

1. `git rev-parse HEAD` (signale s'il diffère).
2. `git diff origin/main...HEAD --stat` et `git diff origin/main...HEAD --name-status`, puis vérifie rapidement :
   1. Pré-remplissage `firstname`/`lastname` sur `profile_complete_screen`.
   2. Caméra seule pour la photo de profil chauffeur (upload de fichiers conservé pour KYC/véhicule).
   3. Champ code postal/zip retiré de `profile_complete_screen`, `edit_profile_screen`, `profile_screen`.
   4. Boutons Modifier/Supprimer avant soumission sur documents KYC et photo véhicule.
   5. URL `http`/`https` cliquable sur Rider Rules (`url_launcher`).
   6. Aucun fichier parasite (`task_done.md`, prompts, rapports…) dans le diff.
3. Flutter **3.44.8** : s'il n'est pas déjà dans `/tmp/flutter-sdk`, installe-le hors dépôt :
   `curl -fsSL https://storage.googleapis.com/flutter_infra_release/releases/stable/linux/flutter_linux_3.44.8-stable.tar.xz | tar -xJ -C /tmp && mv /tmp/flutter /tmp/flutter-sdk`
   N'utilise PAS Flutter 3.50.1. Affiche `/tmp/flutter-sdk/bin/flutter --version`.
4. `/tmp/flutter-sdk/bin/flutter pub get`, puis `/tmp/flutter-sdk/bin/flutter analyze` et `/tmp/flutter-sdk/bin/flutter test`.
5. `git status --porcelain` à la fin (si un fichier suivi a changé, restaure-le et signale-le).

## Sortie : écris `/tmp/task_done.md` (rien dans le dépôt), puis arrête-toi.
- 1re ligne exactement `{"status":"pass"}` (ou `{"status":"fail"}`)
- puis `VERDICT: PASS` ou `VERDICT: FAIL`
- SHA vérifié
- résumé des 6 points (OK/KO chacun)
- lignes exactes de sortie de `flutter analyze` et `flutter test` (version Flutter comprise)

PASS seulement si les 6 points sont OK et que analyze (0 issue) et test (tous passés) ont réellement réussi sous Flutter 3.44.8.
