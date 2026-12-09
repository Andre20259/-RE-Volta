<p align="center">
  <img src="revolta/assets/icon/icon.png" alt="Tampinha, the app's mascot" width="120">
</p>

<h1 align="center">(RE)Volta</h1>

<p align="center">
  Scan a drink container, find out if it's a <b>Volta</b> container, and always know how much deposit money is waiting for you at home.
</p>

<p align="center">
  <img src="docs/screenshots/app-en-light.png" alt="Wallet, Volta result, product form and history in English, light mode">
  <img src="docs/screenshots/app-pt-dark.png" alt="Wallet, not-Volta result, settings and history in Portuguese, dark mode">
</p>

## Why

Since 2026, Portugal's deposit-and-refund system (SDR, branded **Volta**) adds a **€0.10 deposit** to single-use plastic bottles and metal cans of up to 3 L. You get it back by returning the empty container to a Volta machine.

Two things get in the way:

- **Not every container is accepted.** Old stock without the Volta symbol, drinks bought abroad and glass bottles are all rejected at the machine.
- **Nobody knows how much is waiting.** The official *Volta Consumidor* app checks eligibility and maps collection points, but doesn't keep a balance.

(RE)Volta adds that wallet. The app shows itself as **Retorna**.

## Features

- **Scan:** read the barcode (EAN-13/EAN-8) with the camera, or type the number in.
- **Validate:** say whether it's a Volta container, and if not, why.
- **Wallet:**
  - Each Volta container adds its deposit automatically. A 6-pack adds €0.60.
  - **Undo** takes back the last scan.
  - Swipe left or long-press a scan to remove a container that got damaged or lost.
  - **I returned them** empties the wallet after a trip to the machine and adds it to an all-time returned total.
- **History and statistics:** every container ever scanned, and a gold, silver and bronze podium of the three drinks you consume most.
- **Collaborative:** when nobody knows a barcode yet, the app asks the person for the name, capacity, type, material and whether it shows the Volta symbol. The answer is shared with every phone through Cloud Firestore, so nobody is asked twice. Open Food Facts pre-fills what it knows.
- **Portuguese and English, light and dark mode,** each following the phone by default.
- **Works offline with no account.** Optional **Google sign-in** backs up the wallet, history and settings, and brings them back on another phone.
- **Coach marks:** the first time each screen appears, it points at its real buttons one at a time. Settings → How the app works shows them again.
- **Tampinha,** a little bottle mascot who waves, cheers for Volta containers, and is sad for the rest.

## How a barcode is decided

1. **Shared database (Firestore):** about 3,360 Portuguese drinks, plus every product people have added in the app.
2. **Built-in list:** the same catalogue bundled in the app (`revolta/assets/products.json`). It answers offline, or when the database doesn't reply within 3 s.
3. **Open Food Facts:** pre-fills the form below when it knows the product.
4. **Ask the person:** what they answer decides the result and is saved for everyone.

A product counts as Volta when it carries a deposit. For products people describe, that means all of the following:

- a can or a bottle (not a carton);
- plastic or metal (not glass);
- 3 L or less;
- shows the Volta symbol.

These follow the official rules:

- **Covered:** single-use bottles and cans in plastic, metal or aluminium up to 3 L, with the Volta symbol.
- **Excluded:** single-use glass, reusable packaging, oil in PET, drinks with more than 25% dairy, and anything without the symbol.

## Built with

| | |
|---|---|
| App | [Flutter](https://flutter.dev) (Dart 3.13), Android first; iOS builds from the same code on macOS |
| Barcode scanning | [mobile_scanner](https://pub.dev/packages/mobile_scanner), using Google ML Kit on Android |
| On the phone | [shared_preferences](https://pub.dev/packages/shared_preferences) for the wallet, history and settings |
| Cloud | Firebase: Cloud Firestore (shared products and backups) and Authentication with Google Sign-In |
| Product data | [Open Food Facts API](https://world.openfoodfacts.org), plus the bundled catalogue |
| Languages | Flutter `gen-l10n` (ARB files in `revolta/lib/l10n`) |
| Tests | 150 unit and widget tests (`flutter test`), including Portuguese, dark mode and a 320×640 screen |

## Repository layout

```
.
├── revolta/                     The Flutter app (start here)
│   ├── lib/
│   │   ├── data/                Catalogue, shared products, Open Food Facts, Volta rules, account
│   │   ├── state/               Wallet, settings, account sync
│   │   ├── screens/             Wallet, scanner, result, product form, history, settings
│   │   ├── l10n/                English and Portuguese texts
│   │   └── tampinha.dart        The mascot, drawn in code
│   ├── assets/products.json     Built-in product list (generated)
│   ├── tool/                    build_products.py, upload_products.py
│   ├── firestore.rules          Security rules for the shared database and backups
│   └── README.md                Setup, Firebase, build and troubleshooting
├── bebidas_elcorteingles.csv    Source of the product list (edit this, then rebuild)
└── docs/screenshots/            The images above
```

## Getting started

```sh
git clone https://github.com/Andre20259/-RE-Volta.git
cd ./-RE-Volta/revolta
flutter pub get
flutter run
```

The app runs without any further setup, using its built-in product list. The shared database and Google sign-in need a Firebase project. Everything else is in **[revolta/README.md](revolta/README.md)**: Firebase, uploading the product list, sign-in (SHA-1), building an APK, and troubleshooting.

## Data and credits

- **Product list:**
  - The drinks section of El Corte Inglés Portugal's online supermarket (late 2026), with the deposit each product is sold with. Prices are left out.
  - Products checked by photo, and a few cans marked as Volta by hand.
  - Product data changes, so treat it as a starting point that the community corrects.
- **[Open Food Facts](https://world.openfoodfacts.org):** product names and sizes, under the Open Database License.
- **Volta / SDR:** the deposit-and-refund system run in Portugal. This project is not affiliated with Volta, SDR Portugal or El Corte Inglés.

---

Individual project for the DDM course at Universidade Leiria-Oeste (ULO), by André Lopes.
