# FolderFind

FolderFind helps people find original papers at home. Search for a document, then follow the storage trail from the room to the physical file.

Start with [development status](docs/STATUS.md) for the current branch, tested behavior and next task. See [agent instructions](AGENTS.md), [decisions](docs/DECISIONS.md) and the [session handoff](docs/HANDOFF.md) as needed.

## Android preview

<img src="docs/preview/home.png" width="30%" alt="FolderFind home"> <img src="docs/preview/bedroom.png" width="30%" alt="Bedroom with three wardrobes and an AC warranty"> <img src="docs/preview/trail.png" width="30%" alt="Visual location trail">

Version 0.2 starts with an empty catalog. Folders, documents, notes, icons and illustration choices persist across restarts. The screenshots are from the earlier in-memory preview. Its reset warning is obsolete. Camera capture and app lock are pending.

**The only copy is on this phone.** Clearing app data or uninstalling FolderFind erases the catalog. This build has no export or recovery feature. Avoid sensitive records while testing the debug build.

- [Product requirements v0.4](docs/PRD.md)
- [Interactive wireframes](docs/wireframes.html) — open locally in a browser

### Run

The tested setup used Flutter 3.50.3, Dart 3.14.3, JDK 21 and Android SDK 36. Connect an Android device with USB debugging enabled or start an emulator.

If this checkout has the local SDK setup, run `source .tools/env.sh` from the project root first. A fresh clone uses your installed Flutter and Android SDKs.

```sh
flutter doctor -v
flutter pub get
flutter devices
flutter run
```

These commands check the toolchain, resolve dependencies, list available devices and launch the app. If several devices are available, use `flutter run -d <device-id>` with the intended target.

### Try the main flows

1. Add a Bedroom folder, then add an AC warranty document directly inside it.
2. Add a wardrobe and file inside the room. Enter several document names in one batch.
3. Close and reopen the app. Search for a document and follow its location trail.
4. Rename a folder, then confirm the search result reflects its new path.

### Local storage

Drift opens an encrypted SQLite database on a background isolate using SQLite3MultipleCiphers. The Android Keystore protects the wrapping key for a randomly generated database secret. Both the wrapped secret and the database live in app-private, backup-excluded storage. A failed unlock shows a retry screen and does not reset the database.

Writes run inside transactions. The catalog updates only after commit. Foreign keys restrict folder deletion, and triggers enforce valid parent folders and fixed locations. The schema starts at version 1.

### Verify

```sh
dart format --output=none --set-exit-if-changed lib test
flutter analyze
flutter test
flutter build apk --debug
```

These commands check formatting without changing files, analyze the code, run tests and build a debug APK. For the tested 64-bit ARM phone build, use `flutter build apk --debug --target-platform android-arm64`. The output is `build/app/outputs/flutter-apk/app-debug.apk`. Use a compatible signing key for in-place updates. Never uninstall to resolve a signing conflict on a phone with real records.

### Code layout

- `lib/main.dart` defines the Material 3 theme and GoRouter routes.
- `lib/catalog/` contains the hierarchy, search and validation rules, Riverpod controller, repository interface and sample data.
- `lib/ui/` contains browsing, search, document details, forms and common widgets.
- `assets/demo/` contains the storage illustrations from the approved wireframes.

The Android application ID is provisionally `com.folderfind.app`. Confirm the identifier and configure production signing before publishing.
