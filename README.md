# FolderFind

FolderFind helps people find original papers at home. Search for a document, then follow the storage trail from the room to the physical file.

Start with [development status](docs/STATUS.md) for the current branch, tested behavior and next task. See [agent instructions](AGENTS.md), [decisions](docs/DECISIONS.md) and the [session handoff](docs/HANDOFF.md) as needed.

## Android preview

<img src="docs/preview/home.png" width="30%" alt="FolderFind home"> <img src="docs/preview/bedroom.png" width="30%" alt="Bedroom with three wardrobes and an AC warranty"> <img src="docs/preview/trail.png" width="30%" alt="Visual location trail">

Version 0.4 starts with an empty catalog on first install. Folders and documents can each have one optional image, either a built-in illustration or a camera photo. Existing records and sample illustrations remain readable. The screenshots show the earlier in-memory preview. Its reset warning is obsolete.

**The only copy is on this phone.** Clearing app data or uninstalling FolderFind erases the catalog. This build has no export or recovery feature. Avoid sensitive records while testing the debug build.

- [Product requirements v0.4](docs/PRD.md)
- [Interactive wireframes](docs/wireframes.html) — open locally in a browser

### App lock and privacy

In **Settings → Privacy**, turn on **App lock** and confirm. It starts off. Without a device screen lock, you can continue using FolderFind or open Android settings to set one up. Return to FolderFind and enable app lock separately.

With protection on, tap **Lock now** or leave the app to lock it. Reopen with biometrics or your phone’s PIN, pattern or password. Anyone who can authenticate on this phone can open FolderFind. Turning protection off also requires Android verification. If the device screen lock is removed while protection is on, set one up again and authenticate to regain access.

Recent-apps previews are protected in either mode. Enabling app lock blocks screenshots and recording. On Android 12L and earlier, screenshot protection stays on even with app lock off to protect recent-apps previews. The camera always blocks capture.

Normal camera and permission handoffs stay in the same session. Leaving during protected capture closes the camera and discards the unaccepted shot. Unlocking returns to the previous screen while Android keeps the app alive. Unsaved edits can be lost if the process ends. App lock controls access to the interface. Storage encryption is independent.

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

### Startup

Android displays the FolderFind icon on teal in both light and dark mode. Flutter keeps the teal background and shows progress while the encrypted catalog opens. A failed unlock shows Retry. There is no fixed delay.

For startup timing on the ARM64 test phone, use Bash at the project root and run `flutter build apk --profile --target-platform android-arm64` after resolving dependencies. This builds `build/app/outputs/flutter-apk/app-profile.apk` locally without installing it. Profile mode is for performance checks. Verify the signer against the installed build before an authorized update. Android activity launch time and time until the catalog is usable are separate measurements.

### Try the main flows

1. Add a Bedroom folder, then add an AC warranty document directly inside it.
2. Add a wardrobe and file inside the room. Enter several document names in one batch.
3. Close and reopen the app. Search for a document and follow its location trail.
4. Rename a folder, then confirm the search result reflects its new path.
5. In a folder or document editor, tap **Add image (optional)**. Pick a built-in illustration without camera access, then save. For example, use different wardrobe colours to distinguish similar folders.
6. For a real photo, choose **Take photo** and allow camera access. Photograph a non-sensitive object. Try tap-to-focus, flash where supported, **Retake** and **Use photo**. Save the record to finish. Tap a trail image to zoom, then go Back.
7. Use **Change image** to switch between a photo and an illustration or remove the image. Leaving the editor without saving keeps the previous picture.

### Local storage

Drift opens an encrypted SQLite database on a background isolate using SQLite3MultipleCiphers. The Android Keystore protects the wrapping key for a randomly generated database secret. Both the wrapped secret and the database live in app-private, backup-excluded storage. A failed unlock shows a retry screen and does not reset the database.

Writes run inside transactions. The catalog updates only after commit. Foreign keys restrict folder deletion, and triggers enforce valid parent folders and fixed locations. Schema version 1 stores either a legacy illustration name, a private photo reference or no picture.

CameraX captures into memory. The app re-encodes the pixels as JPEG and encrypts the photo and thumbnail separately with a dedicated Android Keystore key. It writes to app-private storage excluded from automatic backup. Before committing a new reference, it checks both files. After commit, it removes files no longer referenced. The next successful startup retries cleanup of abandoned files. There is no gallery import or export.

### Verify

```sh
dart format --output=none --set-exit-if-changed lib test
flutter analyze
flutter test
(cd android && ./gradlew :app:testDebugUnitTest :app:lintDebug)
flutter build apk --debug
```

These commands check formatting without changing files, analyze the code, run Flutter tests, run the Android lock and file tests and lint checks in a Bash subshell, and build a debug APK. The file tests run on the desktop Java runtime. Verify Android Keystore, the camera and gallery exclusion on an authorized phone. For the tested 64-bit ARM phone build, use `flutter build apk --debug --target-platform android-arm64`. The output is `build/app/outputs/flutter-apk/app-debug.apk`. Use a compatible signing key for in-place updates. Never uninstall to resolve a signing conflict on a phone with real records.

### Code layout

- `lib/main.dart` defines the Material 3 theme and GoRouter routes.
- `lib/catalog/` contains the hierarchy, search and validation rules, Riverpod controller, repository interface and sample data.
- `lib/ui/` contains browsing, search, document details, forms and common widgets.
- `android/app/src/main/kotlin/com/folderfind/app/` contains the camera activity, encrypted photo files and Android Keystore integration.
- `assets/demo/` contains the storage illustrations from the approved wireframes.

The Android application ID is provisionally `com.folderfind.app`. Confirm the identifier and configure production signing before publishing.

For the offline ARM64 pilot APK, run `flutter build apk --release --no-pub --target-platform android-arm64` in Bash from the project root after resolving packages. This skips package resolution and builds `build/app/outputs/flutter-apk/app-release.apk` without installing. Release mode still uses the local debug signer. See the [phone checklist](docs/HANDOFF.md) before an authorized upgrade.
