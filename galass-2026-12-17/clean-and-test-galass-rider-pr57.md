Objectif unique : LordThiouk/Galass_Rider, branche fix/client-feedback-2026-12-17 (PR #57). Va droit au but, n'explore pas le dépôt.

1. Supprime le fichier parasite à la racine : `git rm -f task_done.md` (s'il existe). Vérifie avec `git ls-files` qu'aucun autre fichier temporaire ou prompt n'est suivi.
2. Installe Flutter 3.44.8 hors dépôt (jamais 3.50.1), une seule commande :
   `curl -fsSL https://storage.googleapis.com/flutter_infra_release/releases/stable/linux/flutter_linux_3.44.8-stable.tar.xz | tar -xJ -C /tmp && mv /tmp/flutter /tmp/flutter-sdk`
   Puis `/tmp/flutter-sdk/bin/flutter --version` pour confirmer 3.44.8.
3. Lance `/tmp/flutter-sdk/bin/flutter pub get`, puis `/tmp/flutter-sdk/bin/flutter analyze`, puis `/tmp/flutter-sdk/bin/flutter test`.
4. Si un test de la PR échoue à cause d'une petite erreur d'import ou de diff de la PR, corrige-la et relance flutter test.
5. Fais UN seul commit propre (retrait de task_done.md + éventuel correctif). Ne pousse pas, le harnais pousse.
6. Vérifie brièvement `git diff origin/main...HEAD --stat` et le contenu :
   (a) retrait du zip code dans profile_complete_screen.dart et edit_profile_screen.dart ;
   (b) scroll imbriqué corrigé dans ride_service_section.dart (shrinkWrap: true + NeverScrollableScrollPhysics) ;
   (c) pertinence du petit diff de ride_create_form.dart (overflow paiement).
7. Écris /tmp/task_done.md : 1re ligne `{"status":"pass"}` si flutter test passe à 100 % et `git status` est propre, sinon `{"status":"fail"}`. Ensuite : le SHA du commit, les lignes exactes de sortie de flutter analyze et flutter test, et le verdict sur les 3 points (a)(b)(c).
