# FolderFind status

**Start here · 20 December 2026 · Android pilot development, phase 1**

The app helps people find original papers by searching an offline index and following a physical location trail. The Android debug build is **0.2.0+2**. The approved scope is [PRD v0.4](PRD.md). These version numbers are independent.

## Where development resumes

**Next recommended task, pending the owner's go-ahead:** replace the sample illustration picker with optional camera capture and encrypted private photos and thumbnails for folders and documents. Camera capture is part of the pilot. The proposed milestone name v0.3.0 is provisional.

1. Read [Take an optional photo](PRD.md#take-an-optional-photo), [Protect household records](PRD.md#protect-household-records) and [Technology choices](PRD.md#technology-choices). Compare [wireframes](wireframes.html) 25–31 and 13–14.
2. Start at `Editor.choosePhoto` in [editor.dart](../lib/ui/editor.dart) (implemented on `_EditorState`) and `Picture` in [widgets.dart](../lib/ui/widgets.dart). Trace `Entry.picture` through [storage.dart](../lib/catalog/storage.dart).
3. Design a camera adapter and private media store. Preserve existing sample references and schema v1 data. Plan for cancellation, failed writes and interrupted replacement before changing storage.
4. See [HANDOFF](HANDOFF.md#next-implementation-sequence) for the implementation and test order. Avoid unrelated app-lock or backup work in this slice.

## Git and working tree

| Branch | Last application milestone | State at handoff |
|---|---|---|
| `codex/encrypted-storage` | `9399a85` encrypted persistence | Current branch, pushed, matches origin tracking ref |
| `codex/android-foundation` | `0dc0f5e` in-memory preview | Pushed, included in storage history |
| `main` | `9b070f0` PRD and wireframes | Documentation only |

Remote is `dhruv456/folderfind` on GitHub. No merge was performed. Start from the storage branch, not main. For a fresh clone, `git switch codex/encrypted-storage` selects the remote-tracking branch if available.

The tree was clean before this documentation handoff. The handoff files are tracked on the storage branch. Ignored Word drafts, tools and build output remain local. Check `git status -sb` for any newer work.

## Implemented

- Home search, folder grid/list, nested folders, ancestor navigation and separate folder/document groups with direct counts. Bedroom can contain three wardrobes and an AC warranty directly.
- Name-only creation, icons, descriptions and notes, editing, empty folders, confirmation and non-empty folder deletion protection. Batch entry trims lines, ignores blanks and preserves repeats as distinct records.
- Case-insensitive partial search across names and notes, exact document matches first, distinct same-name results, clear/browse recovery, vertical location trail, zoomable illustrations and highlighted document in its folder.
- Empty catalog on first install, local-only warning, encrypted database, Keystore-protected key, transaction-backed changes and retry on storage-open failure. Version 0.1 never persisted its examples.

## Partial, planned and unverified

- **Partial:** image selection, replacement, removal and zoom use bundled SVGs. The database stores an asset name. No camera permission, live capture, actual photo files or encrypted thumbnails exist.
- **Partial:** Settings describes storage and shows camera/lock availability. App authentication, device credential fallback, no-screen-lock guidance and recent-apps masking remain pending.
- **Planned:** complete photo and lock flows, then run the PRD pilot checks and ten-person study. Encrypted export/restore precedes wider release. Moves, sync, sharing, iOS and recognition remain deferred.
- **Unverified:** full airplane-mode matrix, abrupt process death during a batch, key loss on device, privacy audit, large catalogs, multiple devices and release signing. The pilot study has no recorded results.

## Code map and technical debt

- [main.dart](../lib/main.dart) gates startup on storage, configures providers, routes and theme. [catalog.dart](../lib/catalog/catalog.dart) validates writes and derives paths. [storage.dart](../lib/catalog/storage.dart) uses hand-written Drift SQL, schema version 1, with no upgrade path yet.
- [MainActivity.kt](../android/app/src/main/kotlin/com/folderfind/app/MainActivity.kt) supplies the database path and key via `folderfind/storage`. [Manifest](../android/app/src/main/AndroidManifest.xml) disables Android backup. [Gradle](../android/app/build.gradle.kts) still uses debug signing for release.
- [browse.dart](../lib/ui/browse.dart) handles Home, folders and highlighting. [details.dart](../lib/ui/details.dart) handles search, trail and Settings. [editor.dart](../lib/ui/editor.dart) handles forms, batch entry and delete confirmation.
- No confirmed blocking defect. The entire catalog loads into memory, and writes compare snapshots. Scale is unmeasured. The first-save notice checks for an empty catalog, so deleting all records can trigger it again. No recovery exists for lost device data.

## Last verification at the storage milestone

- Formatting and Flutter analysis passed. **14 tests passed** — [6 catalog](../test/catalog_test.dart), [5 widget](../test/app_test.dart), [3 encrypted storage](../test/storage_test.dart). Coverage includes wrong-key refusal, reopen, rollback, parent protection, duplicate names and search navigation. Widget tests use an in-memory repository.
- ARM64 debug APK built and its signature verified. Installed over 0.1 on an Android 14 phone. Created a temporary folder, force-stopped the app, reopened in a new process, verified the folder and removed it. This tested process restart, not a phone reboot. Current connection and catalog contents are unknown.
- Results are from development. No tests were rerun during this documentation-only handoff. See [README](../README.md#verify) for commands.

## Decisions and blockers

No known development blocker. Confirm the next work item with the owner unless the new prompt already specifies it. Camera plugin and file lifecycle are engineering choices still open. Before publication the owner needs to confirm the provisional application ID and signing arrangements. No merge or publishing instruction is pending.
