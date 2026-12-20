# FolderFind agent guide

FolderFind helps households locate original paper documents on one Android phone, offline and without an account. The main task is to find the right room, storage location and file, even when the paper itself has no photo.

## Start here

- Read [docs/STATUS.md](docs/STATUS.md) first. Open only the PRD sections and source files relevant to the request.
- Check `git status -sb` for branch and local changes, then `git log -3 --oneline` for recent commits. Preserve user work and untracked documentation.
- [docs/PRD.md](docs/PRD.md) defines scope. [docs/DECISIONS.md](docs/DECISIONS.md) explains rationale. [docs/HANDOFF.md](docs/HANDOFF.md) holds session-specific troubleshooting.
- Keep feature branches under `codex/`. Confirm the starting branch contains the app. Commit, push, merge or install on a phone only within the user's authorization.

## Working with the owner

- Be concise. Explain unfamiliar product or technical terms in plain language on first use.
- For terminal and PowerShell commands, identify the shell, working directory, purpose, key flags and effects. Group related steps and explain any meaningful risk. Avoid repeating logs.
- State important assumptions and trade-offs. Distinguish approved requirements from proposals and observed behavior from untested expectations.
- Prefer existing components and patterns. Limit diffs to the requested task. Avoid speculative refactors, unrelated upgrades and long context dumps.
- The owner iterates using numbered wireframes and real Android builds. Give precise screens, verification results and remaining gaps.

## Stack and layout

- Tested baseline: Flutter 3.50.3, Dart 3.14.3, JDK 21, Android SDK 36, Gradle 9.5.0. Check [pubspec.yaml](pubspec.yaml) and [pubspec.lock](pubspec.lock) for constraints and resolved versions.
- Flutter Material 3 via `material_ui`, GoRouter, Riverpod, UUIDs, Drift with SQLite3MultipleCiphers (`sqlite3mc`), Kotlin and Android Keystore.
- `lib/main.dart` opens storage, supplies dependencies, defines routes and theme. `lib/ui/` owns screens and shared widgets.
- `lib/catalog/catalog.dart` owns records, hierarchy, validation, controller and repository contract. `storage.dart` implements encrypted persistence. `demo.dart` supplies example data for tests.
- `android/app/src/main/` holds the manifest, resources and Kotlin platform bridge. `assets/demo/` holds sample SVGs. `test/` covers domain behavior, widgets and disk persistence.
- `docs/` contains requirements and design references. Generated output, local SDKs and caches are ignored. Never commit secrets, device IDs, personal data, signing material or local paths.

## Architecture and safeguards

- Follow the existing view → Riverpod controller → repository flow. Keep platform access behind adapters. Widgets must not issue SQL. Keep business rules testable without a device.
- Use Dart formatting and Flutter lints. Use snake_case filenames, UpperCamelCase types, lowerCamelCase members and providers ending in `Provider`. Keep tests in `*_test.dart`.
- Keep record IDs stable and derive paths from parents. A non-null folder icon identifies a folder. Documents must have a folder. Count direct children only. Allow duplicate names. Never infer identity from names.
- Keep the pilot simple. No moves, recursive deletion, mandatory photos, fixed hierarchy, accounts, cloud sync or OCR. Only empty folders can be deleted. Preserve bulk-save atomicity.
- Publish state after successful writes. Preserve schema and old data through explicit migrations and tests. Persisted enum names and picture references are compatibility-sensitive.
- Keep the encrypted driver hook and runtime cipher check. Never enable SQL logging of sensitive values, fall back to plaintext, regenerate a missing key for an existing catalog, clear data or uninstall to fix startup.
- Keep private media and thumbnails encrypted and out of backups, gallery and logs. Use Android Keystore and established libraries. The user's device may hold the only copy.

## Design and verification

- [Interactive wireframes](docs/wireframes.html) are the approved visual reference. [README](README.md) shows Flutter examples. The prototype simulates device features. No Penpot project or MCP naming scheme is recorded.
- Reuse the theme, teal palette and `Heading`, `Picture`, `RecordRow`, `EmptyState` in `lib/ui/widgets.dart`. Preserve Android Back, accessible labels, icon fallbacks, grid/list browsing and the vertical trail.
- From the project root, follow [Run](README.md#run) and [Verify](README.md#verify). In Bash, `source .tools/env.sh` selects local SDKs when present. On PowerShell use installed SDKs on PATH.
- Use `flutter test test/storage_test.dart` for a focused storage check. Run formatting, analysis, the full suite and an Android build for behavior changes. Check native features on an authorized device. Report precise limits.
- Update STATUS after meaningful changes. Replace stale session notes in HANDOFF, carrying forward unresolved items. Append significant choices and their status to DECISIONS. Update README when setup or behavior changes. Change the PRD only with owner approval.
