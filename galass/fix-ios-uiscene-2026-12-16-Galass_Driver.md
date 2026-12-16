# Correctif durable iOS UIScene — Galass_Driver (Galass Driver)

## Contexte
L'app iOS Galass Driver se ferme dès l'ouverture quand elle est compilée avec Xcode 27 (Codemagic « latest » = Xcode 27.2).
Une app Flutter compilée avec le SDK iOS 27 doit adopter le cycle de vie UIScene d'Apple, sinon iOS la termine au lancement.
But : migrer Galass_Driver vers UIScene selon le guide Flutter d'adoption UIScene, pour pouvoir compiler avec Xcode 27.

Tu travailles sur la branche courante `fix/ios-uiscene-2026-12-16` (créée depuis `main`).

## Fichiers à modifier : UNIQUEMENT ces deux-là
- `ios/Runner/AppDelegate.swift`
- `ios/Runner/Info.plist`

## 1. `ios/Runner/AppDelegate.swift`
État actuel sur la branche :
```swift
import Flutter
import UIKit
import Firebase
import GoogleMaps

@main
@objc class AppDelegate: FlutterAppDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    FirebaseApp.configure()
    // Carte Galass (Maps-only GCP key); Firebase uses API_KEY from GoogleService-Info.plist.
    GMSServices.provideAPIKey("<clé existante, inchangée>")
    GeneratedPluginRegistrant.register(with: self)
    application.registerForRemoteNotifications()
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }
}
```

Résultat attendu (forme exacte) :
```swift
import Flutter
import UIKit
import Firebase
import GoogleMaps

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    FirebaseApp.configure()
    // Carte Galass (Maps-only GCP key); Firebase uses API_KEY from GoogleService-Info.plist.
    GMSServices.provideAPIKey("<clé existante, inchangée>")
    application.registerForRemoteNotifications()
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
  }
}
```
Règles :
- Garder tous les imports existants.
- Garder `FirebaseApp.configure()`, l'appel GMSServices.provideAPIKey(...) avec exactement la même clé et le même commentaire, et `application.registerForRemoteNotifications()` dans application(_:didFinishLaunchingWithOptions:).
- Ne déplacer que `GeneratedPluginRegistrant.register(...)` vers didInitializeImplicitFlutterEngine, en l'enregistrant sur `engineBridge.pluginRegistry`.
- Ne changer ni la clé, ni Firebase, ni aucun autre comportement.

## 2. `ios/Runner/Info.plist`
Ajouter, dans le <dict> racine (par exemple juste avant le dernier </dict>), ce bloc, sans rien retirer ni modifier d'autre (garder `UIMainStoryboardFile` = Main, les permissions, `UIBackgroundModes`, etc.) :
```xml
	<key>UIApplicationSceneManifest</key>
	<dict>
		<key>UIApplicationSupportsMultipleScenes</key>
		<false/>
		<key>UISceneConfigurations</key>
		<dict>
			<key>UIWindowSceneSessionRoleApplication</key>
			<array>
				<dict>
					<key>UISceneClassName</key>
					<string>UIWindowScene</string>
					<key>UISceneConfigurationName</key>
					<string>flutter</string>
					<key>UISceneDelegateClassName</key>
					<string>FlutterSceneDelegate</string>
					<key>UISceneStoryboardFile</key>
					<string>Main</string>
				</dict>
			</array>
		</dict>
	</dict>
```
Vérifier que le XML est valide :
```bash
python3 - <<'EOF'
import plistlib
d = plistlib.load(open('ios/Runner/Info.plist', 'rb'))
m = d['UIApplicationSceneManifest']
c = m['UISceneConfigurations']['UIWindowSceneSessionRoleApplication'][0]
assert m['UIApplicationSupportsMultipleScenes'] is False
assert c == {'UISceneClassName': 'UIWindowScene', 'UISceneConfigurationName': 'flutter', 'UISceneDelegateClassName': 'FlutterSceneDelegate', 'UISceneStoryboardFile': 'Main'}, c
print('Info.plist OK')
EOF
```
(ou `plutil -lint ios/Runner/Info.plist` si disponible).

## 3. Vérifications
- `git diff --stat` ne doit montrer que `ios/Runner/AppDelegate.swif`t` et `ios/Runner/Info.plis`t`.
- Lancer `gitleaks` sur les changements si disponible ; s'il n'est pas disponible, le dire dans le compte rendu.

## 4. Commit
- Commit propre sur `fix/ios-uiscene-2026-12-16`, message : `fix(ios): adopte le cycle de vie UIScene pour Xcode 27`
- Ne pousse pas toi-même : le workflow pousse la branche et ouvre la PR brouillon vers `main`.

## Interdits
- Jamais `main` en écriture, jamais de merge, jamais de tag ni de release.
- Ne change PAS la version (`pubspec.yaml`, `lib/environment.dart`, `CHANGELOG.md`).
- Ne touche à aucun autre fichier (Podfile, projet Xcode, Android, Dart, docs).
- N'ajoute aucun secret ni fichier de prompt ou de compte rendu dans le dépôt.

## Compte rendu final
Donne le diff complet des deux fichiers, la sortie de la vérification plist, le résultat `gitleaks` et le SHA du commit.

