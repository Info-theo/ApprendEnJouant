# Version Android : à reprendre plus tard

Noté le 23 décembre 2026.

## Où on en est

- L'application est terminée et fonctionne dans le navigateur (26 tests sur 26 réussis).
- La version Android n'a **jamais été construite ni essayée** sur une tablette.
- Android Studio est présent dans `C:\work\AndroidStudio` (version Chipmunk, avril 2022), mais n'a apparemment jamais été lancé sur ce compte.
- Il manque le **SDK Android** : aucun n'a été trouvé sur l'ordinateur.
- Flutter 3.24.2 est dans `C:\work\flutter`. Il est réglé pour utiliser le Java 17 déjà installé, car celui d'Android Studio (Java 11) est trop ancien. Ce réglage vaut pour tous les projets Flutter.

## Étape 1 : installer le SDK (à faire soi-même, licences Google à accepter)

Prévoir plusieurs Go (29 Go libres sur C: à la dernière vérification).

1. Lancer Android Studio :

   ```powershell
   & "C:\work\AndroidStudio\bin\studio64.exe"
   ```

2. Dans l'assistant de démarrage :
   - ne pas importer d'anciens réglages ;
   - choisir l'installation **Custom** ;
   - mettre le SDK dans `C:\work\AndroidSdk` ;
   - décocher « Android Virtual Device » (tablette simulée, inutile avec une vraie) ;
   - accepter les licences et laisser télécharger.
3. Sur l'écran d'accueil, **More Actions > SDK Manager** :
   - onglet **SDK Platforms** : cocher **Android API 36** ;
   - onglet **SDK Tools** : cocher **Android SDK Command-line Tools (latest)**, et vérifier que **Build-Tools** et **Platform-Tools** sont cochés ;
   - cliquer sur **Apply**.

Si l'API 36 n'est pas proposée, Android Studio est peut-être trop ancien : le mettre à jour, ou installer l'API 36 avec les outils en ligne de commande (`sdkmanager`).

## Étape 2 : relier Flutter au SDK

```powershell
flutter config --android-sdk C:\work\AndroidSdk
```

```powershell
flutter doctor --android-licenses
```

```powershell
flutter doctor
```

Ne pas utiliser `flutter config --android-studio-dir` : avec cette version d'Android Studio, Flutter signalait une version inconnue et un Java introuvable.

## Étape 3 : adapter le projet (pas encore fait)

- Dans `android/app/build.gradle` :
  - `compileSdk = 36` (à la place de `flutter.compileSdkVersion`) ;
  - `minSdk = 24` (à la place de `flutter.minSdkVersion`).
- Raison : `flutter_tts` 4.2.5 (la voix) demande ces versions. `audioplayers` demande `compileSdk` 35.
- Il faudra probablement aussi des outils de construction plus récents. Le projet utilise Gradle 8.3, le plugin Android 8.1.0 et Kotlin 1.8.22, alors que `flutter_tts` est construit avec le plugin Android 8.13.0 et Kotlin 2.2.20. Ces versions se changent dans `android/settings.gradle` et `android/gradle/wrapper/gradle-wrapper.properties`.
- Autre solution si cela bloque : prendre une version plus ancienne de `flutter_tts`.

Déjà fait dans `android/app/src/main/AndroidManifest.xml` : le nom « Lire et compter » et l'autorisation d'utiliser la voix de la tablette.

## Étape 4 : construire et installer

```powershell
flutter test
```

```powershell
flutter build apk
```

Le fichier obtenu sera `build\app\outputs\flutter-apk\app-release.apk`.

Pour l'installer, activer le débogage USB sur la tablette, la brancher, puis :

```powershell
flutter install
```

## Étape 5 : vérifier sur la tablette

- La tablette est sous **Android 7 ou plus récent** (Paramètres > À propos de la tablette).
- Une voix française est installée (réglages de synthèse vocale).
- Les mots et les sons isolés (« b », « ou », « on »...) s'entendent bien.
- Les dessins s'affichent bien : ce sont les emojis de la tablette, les plus récents peuvent manquer sur un vieil Android.
- Les boutons et les lettres tiennent à l'écran, en portrait et en paysage.
- La progression est conservée après fermeture de l'application.

La progression faite dans le navigateur ne sera pas reprise sur la tablette.

## Autres points en suspens

- Version Windows : pas construite. Il faudrait activer le mode développeur de Windows et installer `nuget.exe`.
- Idée proposée : un écran « parent » pour enregistrer les 200 mots avec sa propre voix.
- Le mot « magicien » est toujours dans la liste : à retirer ou non ?
