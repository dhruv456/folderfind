# FolderFind

FolderFind helps people find original papers at home. Search for a document, then follow the storage trail from the room to the physical file.

## Android preview

<img src="docs/preview/home.png" width="30%" alt="FolderFind home"> <img src="docs/preview/bedroom.png" width="30%" alt="Bedroom with three wardrobes and an AC warranty"> <img src="docs/preview/trail.png" width="30%" alt="Visual location trail">

This Flutter build uses an in-memory catalog. **Use sample information only.** Restarting the app resets the catalog. Illustrations stand in for camera photos. Encrypted storage, camera capture and device authentication are still pending.

- [Product requirements v0.4](docs/PRD.md)
- [Interactive wireframes](docs/wireframes.html) — open locally in a browser

### Run

Use Flutter 3.50.3 and Dart 3.14.3, a compatible JDK and the Android SDK. Connect an Android device with USB debugging enabled or start an emulator.

If this checkout has the local SDK setup, run `source .tools/env.sh` from the project root first. A fresh clone uses your installed Flutter and Android SDKs.

```sh
flutter doctor -v
flutter pub get
flutter devices
flutter run
```

The default preview includes the sample household. To try a blank catalog, use `flutter run --dart-define=DEMO=false`.

### Try the main flows

1. Open Bedroom. Three wardrobes and the AC warranty belong directly to the room.
2. Search for “10th”. Tap the wardrobe image to enlarge it. Return to the trail and choose **View folder contents** to highlight the marksheet.
3. Search for “pass”. Compare the locations of the two passports.
4. Add an empty folder, then add multiple documents with one name per line. Try deleting the folder before and after deleting its contents.

### Verify

```sh
dart format --output=none --set-exit-if-changed lib test
flutter analyze
flutter test
flutter build apk --debug
```

### Code layout

- `lib/main.dart` defines the Material 3 theme and GoRouter routes.
- `lib/catalog/` contains the hierarchy, search and validation rules, Riverpod controller, repository interface and sample data.
- `lib/ui/` contains browsing, search, document details, forms and common widgets.
- `assets/demo/` contains the storage illustrations from the approved wireframes.

The Android application ID is provisionally `com.folderfind.app`. Confirm the identifier and configure production signing before publishing.
