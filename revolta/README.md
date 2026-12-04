# Retorna

Flutter app that checks whether a bottle or can is a Volta container and
keeps a wallet of the deposits you can get back.

## Requirements

- **Flutter 3.47 or newer** (Dart 3.13). Check with `flutter --version`.
- **Android:** Android Studio with an emulator, or an Android phone with
  USB debugging turned on.
- **iOS:** a Mac with Xcode. iOS builds only work on macOS.

Run `flutter doctor` and fix any errors for the platform you want to use
before going further.

## Get the code

```sh
git clone https://github.com/Andre20259/-RE-Volta.git
cd ./-RE-Volta/revolta
flutter pub get
```

The `./` matters: without it, `cd` reads `-RE-Volta` as an option and fails.

## Run

Start an emulator (or plug in a phone), then:

```sh
flutter devices           # list what's connected
flutter run               # run on the only device
flutter run -d <id>       # or pick one from `flutter devices`
```

While it's running, press `r` for hot reload, `R` for hot restart and `q` to
quit.

### Trying it out

Point the camera at a barcode, or on the scanner screen tap
**Type the code instead** and enter one of these codes:

| Code            | Product                  | Result              |
|-----------------|--------------------------|---------------------|
| `5601163108715` | Luso Fruta 1 L           | Volta, +€0.10       |
| `5601163101129` | Luso pack of 6, 0.5 L    | Volta, +€0.60       |
| `5601163002716` | Luso 7 L jug             | Not a Volta container |

The known products live in the shared Firestore database (see below);
`assets/products.json`, built from `../bebidas_elcorteingles.csv` with
`python tool/build_products.py`, is the copy inside the app that answers when
the database can't (offline, or no reply within 3 s, and the product isn't in
the phone's Firestore cache). Any other
valid barcode (try `5601234000016`) opens a short form asking for the name,
capacity, type, material and whether it shows the Volta symbol; when
[Open Food Facts](https://world.openfoodfacts.org) knows the product, the
form comes pre-filled (except the symbol). The answer is shared with everyone
(see below). A number with a wrong check digit shows
"Product not found".

## Shared products (Firebase)

The whole product list and the products people describe in the app are in
Cloud Firestore (`products/{barcode without leading zeros}`), so every phone
sees the same, up-to-date list. Without this setup the app still works from
the bundled file, but described products are only remembered until the app
closes.

This repo is already set up for the project `revolta-1ba59`: the app id is
`pt.ulo.revolta`, `android/app/google-services.json` is in place and the
Google Services Gradle plugin is added. To use your own Firebase project
instead:

1. At [console.firebase.google.com](https://console.firebase.google.com),
   create a project (the free Spark plan is enough; Analytics isn't needed).
2. **Add app → Android** with the package name `pt.ulo.revolta` (the
   `applicationId` in `android/app/build.gradle.kts`), download
   `google-services.json` and replace `android/app/google-services.json`.
   Skip the console's "Add Firebase SDK" step: the Gradle plugin is already
   in `android/settings.gradle.kts` and `android/app/build.gradle.kts`, and
   the Flutter plugins bring the libraries.
3. **Build → Firestore Database → Create database**: pick a location near you
   (e.g. `europe-southwest1`) and **production mode**.
4. **Firestore → Rules**: paste the contents of `firestore.rules` and click
   **Publish**. Don't use test mode: the rules are what stop people from
   overwriting entries or saving wrong deposits.
5. Upload the product list (and again after each `build_products.py`):
   **Project settings → Service accounts → Generate new private key**, save
   the key **outside this repo** (it gives full access to the project), then
   in `revolta/`:
   ```sh
   pip install firebase-admin
   python tool/upload_products.py C:\path\to\the-key.json
   ```
6. `flutter run`, describe an unknown product, and check it appears under
   **Firestore → Data → products**. Scan it on a second phone: no form.

`google-services.json` holds no secrets; the rules are the protection. If the
`flutter run` output says "Shared products off (Firebase not set up)", the
file is missing or its package name doesn't match the `applicationId`.

A wrong entry can be fixed or deleted in the Firebase console; the app can
only add products, never change them.

### Account backup (optional)

**Settings → Sign in with Google** backs up the wallet, the history and the
settings to `users/{uid}` and brings them back on another phone or after a
reinstall (checked when the app starts). Without signing in nothing leaves
the phone. While `google-services.json` has no web client (step 4) or the
Google provider is off (step 1), the button says sign-in isn't set up.

1. **Firebase console → revolta-1ba59 → Build → Authentication → Get
   started → Sign-in method → Google → Enable**, pick the project support
   email, **Save**.
2. Get the debug SHA-1 (Windows):
   ```powershell
   cd C:\-RE-Volta\revolta\android
   .\gradlew signingReport
   ```
   (SHA1 under `Variant: debug`), or
   ```powershell
   & "C:\Program Files\Android\Android Studio\jbr\bin\keytool.exe" -list -v -keystore "$env:USERPROFILE\.android\debug.keystore" -alias androiddebugkey -storepass android -keypass android
   ```
   The release APK is also debug-signed, so one fingerprint covers both;
   another PC has a different debug key and needs its own fingerprint.
3. **Project settings → General → Your apps → pt.ulo.revolta → Add
   fingerprint**, paste the SHA-1, **Save**.
4. Download `google-services.json` again and replace
   `android/app/google-services.json`. The new one must have an
   `oauth_client` entry with `"client_type": 3` (the web client id Google
   sign-in needs); the old one has `"oauth_client": []`.
5. **Firestore → Rules**: paste the updated `firestore.rules`, **Publish**.
6. `flutter run` → **Settings → Sign in with Google**, then check
   **Firestore → Data → users/{uid}**. On a second phone or after a
   reinstall, sign in and check the wallet comes back.

If "Couldn't sign in" appears with a working connection, look at the
`Account:` lines in the `flutter run` output. Common causes: the SHA-1 of the
PC that built the app isn't added (`[28444] Developer console is not set up
correctly`, steps 2–4) or the updated rules aren't published
(`permission-denied`, step 5).

If both the phone and the account have a different, non-empty wallet, the
app asks once which one to keep; the other is replaced. The phones only
compare with the backup when the app starts, and the last change wins: use
one phone at a time, and after switching phones open the app while online.

To delete someone's backup, first sign out in **Settings** on every phone
signed in to that account (otherwise a phone uploads it again with its next
change), then delete it in the console (**Firestore → Data → users → the
uid**, and the user under **Authentication → Users**).

## Build

### Android

```sh
flutter build apk --release
```

The APK ends up in `build/app/outputs/flutter-apk/app-release.apk`. Install it
on a connected phone with `flutter install`, or copy the file to the phone.

The release build is signed with the debug key, which is fine for testing but
won't be accepted by the Play Store.

### iOS (macOS only)

```sh
flutter build ios --release
```

Before the first build, open `ios/Runner.xcworkspace` in Xcode and pick a
team under **Signing & Capabilities**. To install on an iPhone, connect it and
use `flutter run --release`.

## Checks

```sh
flutter analyze   # lint and type errors
flutter test      # widget tests in test/
```

## Troubleshooting

- **Build fails with "file in use" or access errors on Windows:** if the
  project is inside OneDrive, pause syncing or move the project to a folder
  outside OneDrive. OneDrive locks files in `build/` and `.dart_tool/` while
  Flutter is writing them.
- **Odd errors after pulling changes:** run `flutter clean` then
  `flutter pub get`.
