# Task — revue lecture seule du correctif iOS UIScene — Galass_Driver PR #22 (Galass Driver)

Agent: **task** (opencode). **REVUE EN LECTURE SEULE** de la PR #22 de `LordThiouk/Galass_Driver`, branche `fix/ios-uiscene-2026-12-16` (HEAD attendu `773dd92217a2b781270cf968d71532ab07e87e17`), base `main`.

## Règles absolues
- Ne modifie AUCUN fichier du dépôt, ne crée aucun fichier dans le dépôt (pas de rapport, pas de prompt).
- Aucun `git commit`, aucun `git push`, aucun merge, aucun commentaire ni changement d'état de la PR.
- N'affiche aucune clé, aucun jeton, aucun secret (par exemple la clé Google Maps de AppDelegate) : cite seulement le nom.
- Recherches : exclure `node_modules`, `.git`, `build`, `ios/Pods`, `.dart_tool` (`rg --glob '!node_modules' --glob '!.git' --glob '!ios/Pods'`). Arrête après deux recherches vides.

## Étapes
1. `git rev-parse HEAD` et `git fetch origin main` (si le fetch échoue, utilise `origin/main` local et dis-le).
2. `git diff --stat origin/main...HEAD` et `git diff origin/main...HEAD`. Lis le diff complet.
3. Contrôles :
   1. `ios/Runner/AppDelegate.swift` : adopte `FlutterImplicitEngineDelegate` ; `GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)` est déplacé dans `didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge)` et n'est plus appelé dans `application(_:didFinishLaunchingWithOptions:)` ; `FirebaseApp.configure()`, `GMSServices.provideAPIKey(...)` (même clé qu'avant, compare sans l'afficher) et `application.registerForRemoteNotifications()` sont conservés, ainsi que les imports et `return super.application(...)` ; syntaxe Swift correcte (accolades, signatures) ; aucune clé ou secret ajouté.
   2. `ios/Runner/Info.plist` : XML plist valide (`plutil -lint ios/Runner/Info.plist` si disponible, sinon `python3 -c "import plistlib;plistlib.load(open('ios/Runner/Info.plist','rb'));print('plist OK')"`) ; contient un `UIApplicationSceneManifest` valide avec `UIApplicationSupportsMultipleScenes` = false, `UISceneConfigurations` > `UIWindowSceneSessionRoleApplication` > un dict avec `UISceneClassName` = `UIWindowScene`, `UISceneConfigurationName` = `flutter`, `UISceneDelegateClassName` = `FlutterSceneDelegate`, `UISceneStoryboardFile` = `Main` ; aucune clé existante supprimée ou modifiée (compare avec `git show origin/main:ios/Runner/Info.plist`).
   3. Périmètre : seuls `ios/Runner/AppDelegate.swift` et `ios/Runner/Info.plist` changent ; aucun fichier sans rapport, aucun fichier de prompt ou de compte rendu, aucun secret. Lance `gitleaks` si disponible (ex. `gitleaks detect --no-git` ou le binaire des outils du job) sur le diff, sinon `git diff origin/main...HEAD | grep` de motifs de secret, sans afficher de valeur.
   4. `git status --porcelain` à la fin : doit être vide (preuve que la revue n'a rien modifié).
4. Si un contrôle ne peut pas être exécuté (outil absent), dis-le tel quel ; n'invente aucun résultat.

## Sortie (écris dans `/tmp/task_done.md` ET sur stdout, rien dans le dépôt)
```
VERDICT: PASS|FAIL
HEAD: <sha>
FICHIERS MODIFIÉS: <liste>
CONTRÔLES:
- 1 AppDelegate: OK|KO — détail
- 2 Info.plist: OK|KO — détail (résultat plutil/plistlib)
- 3 Périmètre/secrets: OK|KO — détail (gitleaks)
- 4 git status propre: oui|non
FINDINGS:
- [SEVERITY] fichier:ligne — résumé (sans valeur secrète)
PREUVE: extraits de commandes
```
PASS seulement si les 4 contrôles sont OK. Si FAIL : liste les correctifs minimaux, **ne les applique pas**.
