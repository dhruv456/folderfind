# Session handoff · 20 December 2026

Read [STATUS](STATUS.md) first. The previous `codex/camera-encrypted-photos` branch contains the 0.3.0 implementation and tests. Build 5 adds the startup fix on top of build 4’s illustration picker. The owner authorized an in-place update and a timed cold start to Home. The profile APK was installed successfully and the owner confirmed the startup appearance. No records or camera were opened.

## Device regression checklist · 0.4.0+6

Use only disposable records in airplane mode. Verify the signer before an in-place upgrade. Never remove the owner’s real screen lock to test recovery. Use a separate test device for credential changes.

1. **35–36** Verify lock starts off after upgrade and that recent apps hides a test record. Check Cancel, enable, Lock now and cold start. Inspect screenshots, screen recording and recent apps on Android 13+ and an older device. The older device blocks capture in both modes.
2. **37** Without a phone credential, confirm the warning, normal browsing, Android settings shortcut and status refresh. Setting a phone credential should leave app lock off until explicitly enabled.
3. **38–39** Try biometrics and PIN, pattern or password with and without biometrics enrolled. Check failed attempts, Back, Home, switching apps, phone lock, screen off during authentication and return from settings. Look for a content flash or a second prompt. Cancel disabling and restart to check persistence. Then authenticate to disable.
4. Leave an unsaved editor and a bulk form. Check text after unlock. Try camera permission grant and denial, Back, Retake and Use photo without extra prompts. Background during preview and review should close protected capture and lock the editor. Verify saved images after restart. On a disposable device only, remove the phone credential with app lock enabled and verify setup and reauthentication are required.

## Previous startup checks

- Android reported a cold launch of 1,220 ms for profile build 5 and 3,077 ms for debug build 4, each measured once after installation. These times include different build modes. The Home controls were verified separately. No screenshots of the phone or visual measurements of the black interval were taken.
- The profile APK contains the encrypted SQLite driver, the same signing certificate as build 4 and the new launch theme for Android 12+ and earlier versions. The build emitted a Cupertino icon font warning. FolderFind uses Material icons.
- Two startup widget tests cover waiting for storage, an unlock failure and retry. Keep the retry callback synchronous inside setState. The old expression returned a Future, causing a Flutter debug assertion.
- The first incremental Android debug build after consolidating splash resources failed to link `drawable/launch_background`. The file was present. Repeating the Gradle verification tasks with `--rerun-tasks` regenerated the resources and passed.
- On the next authorized walkthrough, check a launch in both device themes and the transition to Home. The [README](../README.md#startup) explains how to reproduce the profile build.

## Phone checks for regression testing

The owner confirmed the v0.3.0 checks passed. GitHub main and tag v0.3.0 point to f7f0248. The local branch `codex/app-lock-privacy` now contains the v0.4.0+6 implementation. The in-place upgrade from v0.3.0+5 to v0.4.0+6 succeeded on Android 14 with matching signers and unchanged first-install time. No household data was inspected. The owner reported all applicable walkthrough steps passed. Separate coverage remains for screen 37 on an unsecured test device, older Android, screen recording, camera interruptions and unsaved forms.

With authorization, use non-sensitive test objects and new temporary records only. Preserve the existing installation and all household data.

1. In airplane mode, tap **Add image (optional)** and select a wardrobe drawing. Save, reopen and try **Change image**. Verify no permission prompt until **Take photo**. For the camera flow, check [wireframes](wireframes.html) 25–26. Deny camera access and save a name-only folder. Reopen the editor and use Android settings to grant access. Check the permission row on return.
2. For screens 27–28, try portrait and landscape photos of a file label. Test tap-to-focus, flash where present, Back, Retake, Use photo and Save. Verify orientation, detail and zoom.
3. For screens 29–31, cancel a replacement and check the original. Confirm removal, back out without saving, then repeat and save. Check a second same-name document is unaffected.
4. Check thumbnails in grid, list, search and the vertical trail. On screens 13–14, enlarge the photo and return to the same step. Verify a document without a picture still has its full trail.
5. Verify restart, gallery and backup exclusion, private encrypted file cleanup, and interruption before and after saving a replacement. Avoid copying photos or private paths into logs. Use a disposable test environment for key-loss or destructive fault simulations.

## Findings that save time

- Run commands from the checkout root. Its path contains a space, so quote paths. Flutter and Android tools were installed under ignored `.tools/`. In Bash, `source .tools/env.sh` sets the SDK paths, Gradle home and package cache for that shell. A fresh clone needs its own SDK setup.
- Initial Gradle wrapper download timed out. The verified smaller binary distribution and checksum are now in [wrapper properties](../android/gradle/wrapper/gradle-wrapper.properties). Concurrent retries contended for a build lock. Let one build finish. The successful retry used IPv4 preference and finite Java connect/read timeouts. Do not assume these flags are always needed.
- Sandbox restrictions blocked package downloads, Flutter test sockets, Android Debug Bridge (ADB) and Git writes. Use the environment's approval flow for the specific operation. If the analysis server cannot write its home directory, `HOME="$PWD/.tools" flutter analyze --no-pub` worked for analysis in this checkout. Avoid changing HOME for signing or device access.
- Old logs can mislead. Local `.tools/tests.log` and `.tools/build.log` include failed attempts. The successful runs were recorded in `.tools/check.log` and `.tools/gradle.log`. None of these files are tracked or necessary for a fresh clone.
- A photo dialog and underlying screen both exposed a Back tooltip. The widget test uses the system Back event to avoid an ambiguous finder. The Material import was switched to `material_ui` after SDK deprecation warnings.
- The APK install completed before the private database directory appeared. Wait for the app to finish opening. The device's UI automation tool also reported success but returned no XML via standard output. A temporary on-device hierarchy file worked. Keep checks scoped to FolderFind, avoid capturing personal content and clean up only your own test data.
- Native file tests use standard Java AES keys. They exercise the same file code as the app. They cannot establish device-specific Android Keystore behavior. The debug manifest retains Flutter’s development internet permission. No network traffic audit has been run.
- The app stages an encrypted pair on Use photo. A failed record save retains the draft for retry. Only the repository removes committed photos. Cleanup runs after a successful catalog open, never after a failed unlock. Keep the photo key separate from the existing database key.
