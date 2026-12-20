# FolderFind status

**Start here · 20 December 2026 · Android pilot development, phase 1**

The app helps people find original papers by searching an offline index and following a physical location trail. The installed ARM64 release-mode pilot build is **0.4.0+6**. The approved scope is [PRD v0.4](PRD.md). These version numbers are independent.

## Where development resumes

The owner confirmed the v0.3.0 checks and the applicable [screens 35–39](wireframes.html) walkthrough on Android 14 passed. **0.4.0+6** implements optional app lock on `codex/app-lock-privacy`. See the [handoff checklist](HANDOFF.md) for remaining device coverage.

## Git and working tree

| Branch | Last application milestone | State at handoff |
|---|---|---|
| `codex/camera-encrypted-photos` | 0.3.0+5 camera, illustrations and startup | Merged into main |
| `codex/encrypted-storage` | `9399a85` encrypted persistence | Pushed through handoff `bbe9b9d`, base of this branch |
| `codex/android-foundation` | `0dc0f5e` in-memory preview | Pushed, included in storage history |
| `main` | `f7f0248` tagged v0.3.0 | Pushed and verified |
| `codex/app-lock-privacy` | Based on v0.3.0 | 0.4.0+6 tested on Android 14 |

Check `git status -sb` before changing branches.

## Implemented

- Home search, folder grid/list, nested folders, ancestor navigation and separate folder/document groups with direct counts. Bedroom can contain three wardrobes and an AC warranty directly.
- Name-only creation, icons, descriptions and notes, editing, empty folders, confirmation and non-empty folder deletion protection. Batch entry trims lines, ignores blanks and preserves repeats as distinct records.
- Case-insensitive partial search across names and notes, exact document matches first, distinct same-name results, clear/browse recovery, vertical location trail, zoomable illustrations and highlighted document in its folder.
- Empty catalog on first install, local-only warning, encrypted database, Keystore-protected key, transaction-backed changes and retry on storage-open failure. Version 0.1 never persisted its examples.
- Android launch themes use the teal background and app icon in both device themes. Flutter shows progress while opening encrypted storage and on Retry. There is no added wait.
- One optional image per folder or document. Choose a built-in drawing (nine folder options and one paper illustration) or take a photo. Only **Take photo** requests camera access. Includes Android settings recovery, rear camera, focus, flash where available, preview, retake, confirmed removal, encrypted files, thumbnail views and zoom. Existing sample picture references still work.
- App lock starts off. Settings offers confirmation, screen-lock setup, Lock now and authenticated disable. Android handles biometrics and device credentials. A native lock screen covers Flutter on launch or departure when enabled. Recent-apps protection applies in both modes.

## Planned and unverified

- **Planned:** verify app lock on devices, then run the PRD pilot checks and ten-person study. Encrypted export/restore precedes wider release. Moves, sync, sharing, iOS and recognition remain deferred.
- **Unverified:** full airplane-mode matrix, abrupt process death during a batch, key loss on device, privacy audit, large catalogs, multiple devices and release signing. The pilot study has no recorded results.

## Code map and technical debt

- [main.dart](../lib/main.dart) gates startup on storage, configures providers, routes and theme. [catalog.dart](../lib/catalog/catalog.dart) validates writes and derives paths. [storage.dart](../lib/catalog/storage.dart) uses hand-written Drift SQL, schema version 1, with no upgrade path yet.
- [MainActivity.kt](../android/app/src/main/kotlin/com/folderfind/app/MainActivity.kt) supplies the database path and key via `folderfind/storage`. [Manifest](../android/app/src/main/AndroidManifest.xml) disables Android backup. [Gradle](../android/app/build.gradle.kts) still uses debug signing for release.
- [privacy_setting.dart](../lib/ui/privacy_setting.dart) uses the [Android adapter](../lib/privacy.dart) over `folderfind/privacy`. [AppLock.kt](../android/app/src/main/kotlin/com/folderfind/app/AppLock.kt) owns window protection, the lock screen and Android authentication. LockSession tracks the current session.
- [photos.dart](../lib/catalog/photos.dart) connects Flutter to the Android camera and photo store. [CameraActivity.kt](../android/app/src/main/kotlin/com/folderfind/app/CameraActivity.kt) owns preview and review. [PhotoFiles.kt](../android/app/src/main/kotlin/com/folderfind/app/PhotoFiles.kt) owns authenticated encryption and cleanup. [Picture](../lib/ui/widgets.dart) resolves icons, legacy illustrations, thumbnails and full images.
- [browse.dart](../lib/ui/browse.dart) handles Home, folders and highlighting. [details.dart](../lib/ui/details.dart) handles search, trail and Settings. [editor.dart](../lib/ui/editor.dart) handles forms, batch entry and delete confirmation.
- No confirmed blocking defect. The entire catalog loads into memory, and writes compare snapshots. Scale is unmeasured. The first-save notice checks for an empty catalog, so deleting all records can trigger it again. No recovery exists for lost device data.

## Verification for 0.4.0+6

- Dart formatting and analysis passed. 29 Flutter tests passed, including Settings with simulated device status, cancellation, setup, Lock now and authenticated disable. Eight native JVM tests passed, covering lock transitions and encrypted photo files. Android lint reported zero errors and nine warnings, including dependency updates.
- ARM64 release-mode APK built. Verified version 0.4.0+6, bundled sqlite3mc, no internet permission and a valid signature matching the previous local profile APK. The signer is still the development key. The existing Cupertino icon font warning remains.
- Installed in place over 0.3.0+5 on Android 14 after matching the installed APK signer. Android confirmed version 6 and the original first-install time. The owner reported existing records, photos and applicable app lock walkthrough steps working. Screen 37 without a device credential and older Android versions still need separate verification.

## Last verification for 0.3.0+5

- Formatting and Flutter analysis passed. **27 Flutter tests passed** across [catalog](../test/catalog_test.dart), [navigation](../test/app_test.dart), [photo UI](../test/photo_test.dart), [encrypted storage](../test/storage_test.dart) and [startup](../test/startup_test.dart). Camera and photo adapters are simulated in Flutter tests.
- **Four native file tests passed** on the Java runtime, covering encrypted round trips, tampering, wrong keys, missing keys, cleanup and interrupted writes. Android lint reported 0 errors and 8 warnings about available dependency updates, backup configuration and existing resources.
- ARM64 debug APK built and signature verified. Updated the authorized phone in place from 0.2.0+2 to 0.3.0+3, then to 0.3.0+4. Verified Home on both builds. The picker was visually checked with demo data in a Flutter test. The build 4 phone check was limited to Home. No records inspected or edited. The owner subsequently confirmed the camera checklist passed. Independent Keystore inspection and process interruption during replacement remain unverified.
- Build 5 used Flutter profile mode. Verified its signature against build 4, inspected the packaged Android launch themes and installed in place. Android reported 1,220 ms for a cold launch versus 3,077 ms for debug build 4. One sample each, with a build mode change. Checked Home labels separately. The owner confirmed startup looks good. No frame recording or time-to-interactive measurement.
- See [README](../README.md#verify) for commands. Before publication, confirm the provisional application ID and signing arrangements.
