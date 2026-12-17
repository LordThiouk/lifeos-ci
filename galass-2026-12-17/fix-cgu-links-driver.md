# Correctif ouverture des liens CGU/Politique — Galass_Driver

## Objectif
Garantir que tout lien `http://` ou `https://` présent dans l écran CGU / Politique de confidentialité (`lib/presentation/screens/privacy_policy/privacy_policy_screen.dart`) s ouvre de façon fiable sur **Android 11+** et **iOS** (TestFlight).

## Règles strictes
- Travaille uniquement sur la branche courante `fix/cgu-links-2026-12-17`.
- **Flutter obligatoire : version `3.44.8`** (JAMAIS `3.50.1`). Si Flutter 3.44.8 n est pas déjà disponible, installe-le dans `/tmp/flutter-sdk` (en dehors du dépôt) et mets `/tmp/flutter-sdk/bin` en tête du `PATH`.
- **Ne commite JAMAIS `task_done.md` ni aucun fichier temporaire** dans le dépôt.

## Changements à réaliser
1. **Android (`android/app/src/main/AndroidManifest.xml`) :**
   - Dans le bloc `<queries>` existant (sans rien supprimer de ce qui y est déjà), ajoute les deux `<intent>` pour `android.intent.action.VIEW` avec `<data android:scheme="https" />` et `<data android:scheme="http" />`.
2. **iOS (`ios/Runner/Info.plist`) :**
   - Ajoute `LSApplicationQueriesSchemes` contenant `https` et `http` (en conservant tout le reste du plist intact et valide XML).
3. **Écran CGU / Politique (`lib/presentation/screens/privacy_policy/privacy_policy_screen.dart`) :**
   - Ajoute un helper testable (ex. `launchPolicyUrl(String url, ...)` ou fonction dédiée) qui :
     - parse l URL avec `Uri.tryParse(url.trim())`,
     - n autorise strictement que les schémas `http` et `https` (refuse `javascript:`, `file:`, etc. et retourne `false`),
     - ouvre le lien via `launchUrl(uri, mode: LaunchMode.externalApplication)` (avec fallback `LaunchMode.platformDefault` si `externalApplication` retourne `false`), sans dépendre d un `canLaunchUrl` bloquant.
   - Branche ce helper sur `onTapUrl` du `HtmlWidget` dans `privacy_policy_screen.dart`.
   - Si le HTML contient des URLs `https://...` ou `http://...` en texte brut (hors balise `<a>` et hors attributs HTML), transforme-les proprement en balises `<a href="...">...</a>` avant passage à `HtmlWidget` (ou via une petite fonction pure bien testée qui ne casse pas les `<a href="...">` ni les attributs `src="..."` existants).
4. **Tests (`flutter test`) :**
   - Ajoute un test dédié (ex. `test/presentation/screens/privacy_policy/privacy_policy_url_test.dart`) qui vérifie :
     - l ouverture d une URL `https://...` et `http://...`,
     - le rejet d une URL non-`http(s)` (`javascript:`, vide, invalide),
     - la linkification d une URL en texte brut sans casser un `<a href="...">` existant.
   - Lance `flutter test` (sur le nouveau test ET la suite complète) et assure-toi que tout passe.
5. **Commit, push & PR :**
   - Vérifie `git status` : aucun fichier temporaire, aucun `task_done.md` suivi.
   - Commit propre, `git push -u origin fix/cgu-links-2026-12-17`, puis ouvre une PR vers `main` avec `gh pr create`.

## Sortie attendue (`task_done.md`, NON commité)
- Première ligne : `{"status":"pass"}` ou `{"status":"fail"}`.
- SHA du commit, URL de la PR, liste des fichiers modifiés, version Flutter exacte et résultat exact de `flutter test`.