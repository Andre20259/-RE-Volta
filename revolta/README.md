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

The known products are in `assets/products.json`, built from
`../bebidas_elcorteingles.csv` with `python tool/build_products.py`. Any other
valid barcode (try `5601234000016`) opens a short form asking for the name,
capacity, type, material and whether it shows the Volta symbol; the answer is
shared with everyone (see below). A number with a wrong check digit shows
"Product not found".

## Shared products (Firebase)

Products people describe in the app are saved in Cloud Firestore so every
phone recognises them. Without this setup the app still works, but those
products are only remembered until the app closes.

1. Install Node.js, then run `npm install -g firebase-tools`, `firebase login`
   and `dart pub global activate flutterfire_cli`. Add
   `%LOCALAPPDATA%\Pub\Cache\bin` to your PATH.
2. At [console.firebase.google.com](https://console.firebase.google.com),
   create a project (the free Spark plan is enough; Analytics isn't needed).
3. **Build → Firestore Database → Create database**: pick a location near you
   (e.g. `europe-southwest1`) and **production mode**.
4. **Firestore → Rules**: paste the contents of `firestore.rules` and click
   **Publish**. Don't use test mode: the rules are what stop people from
   overwriting entries or saving wrong deposits.
5. In `revolta/`, run
   `flutterfire configure --project=<your-project-id> --platforms=android`.
   It adds `android/app/google-services.json` and the Google Services Gradle
   plugin. These files hold no secrets; the rules are the protection.
6. `flutter run`, describe an unknown product, and check it appears under
   **Firestore → Data → products**. Scan it on a second phone: no form.

A wrong entry can be fixed or deleted in the Firebase console; the app can
only add products, never change them.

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
