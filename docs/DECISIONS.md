# FolderFind decisions

[PRD v0.4](PRD.md) defines the pilot requirements. [STATUS](STATUS.md) describes delivery. “Final for pilot” means agreed scope for this iteration. “Provisional” identifies implementation choices or future proposals. Alternatives are listed only where discussed.

## Product and design

| Decision and status | Reason and alternatives considered | Consequence |
|---|---|---|
| Locate physical originals. Final for pilot. | A scan alone cannot tell someone which cupboard or file to open years later. | Optimize time to identify the location and time to retrieve the paper separately. A document can be useful without an image. |
| One offline Android phone, no account. Final for pilot. | The owner specified Android. v0.3 planned simultaneous Android and iOS delivery. The owner accepted the simpler Android scope and local privacy model. | No backend dependency or shared catalog. iOS remains a future decision. |
| Flexible folders and documents. Final for pilot. | Household storage varies. A mandatory room-to-shelf structure would make starting with one file harder. | A folder can represent a room, wardrobe, shelf or file. Icons are descriptive. Children may mix folders and documents. Documents always belong to a folder. |
| Defer moves for both record types. Final for pilot. | The owner asked to simplify the first iteration. The previous Move flow required destination browsing, cycle checks, recovery and undo. | Editing keeps the parent fixed. Users should check the location before saving. A standalone file cannot yet be placed under a wardrobe later. Stable parent links leave room for a future move feature. |
| Delete only empty folders. Final for pilot. | Removing an entire branch as proposed in v0.3 could erase many records by mistake. | Confirm deletes and show remaining contents when blocked. Clearing a large branch is intentionally slower. |
| Name-only entry, optional photos and batch entry. Final for pilot. | Photographing dozens of papers slows setup, uses space and can expose sensitive information. | One name per line supports quick entry. Keep duplicate names separate and allow later enrichment. Camera denial must leave entry usable. |
| Visual location trail with optional photos at every folder level. Final for pilot. | The owner's bedroom has three wardrobes. A recognizable landmark in a photo can distinguish them even if the user forgets their names. | A photo-free paper can still have a complete visual route. Show every step with a photo or icon. Tap the image to enlarge it and the name to browse. |
| Search-first Home, grid/list browsing and separate document rows. Approved design baseline. | Retrieval is the expected repeat task. The owner specifically requested seeing a document directly beside nested storage in the Bedroom example and approved the design on mobile. | Keep [screen 03](wireframes.html) as the mixed-content reference. The AC warranty is an example, not required seed data. |
| Backup after the pilot prototype and before wider release. Final priority, design pending. | Rebuilding a household index after phone loss could cost hours. Immediate backup was deferred to keep the prototype focused. | Explain loss risk before first save. Plan password-protected local export and restore without an account. No automatic cloud copies. |

## Engineering and delivery

- **Flutter, Dart, Material 3, GoRouter and Riverpod — approved PRD direction.** Share consistent navigation and state across screens. Use stable IDs so renames preserve routes. No comparative framework evaluation was recorded. The current controller and repository split implements part of the intended MVVM pattern, where a view model handles UI actions outside widgets.
- **Drift and encrypted SQLite with Android Keystore — approved direction.** Records must survive restart and stay private. The v0.1 memory store supported fast UI iteration but lost edits on exit. It remains useful for isolated tests. The new catalog starts empty, without sample households.
- **SQLite3MultipleCiphers, one entries table, custom SQL and a wrapped database key — implemented, provisional details.** These satisfy the local encryption and parent-integrity goals. No competing driver or schema was formally evaluated. Future changes must preserve the existing file, key and record format or supply tested migrations. A wrapped key is a database secret encrypted with a key held by Android Keystore. Storage encryption does not authenticate the person opening the app.
- **Storage before camera — agreed implementation order through v0.2.** The owner prioritized persistence after reviewing the phone preview. Real photos need a private encrypted destination. Sample images allowed earlier UI testing. Camera next, then app lock and backup, is a recommendation. Later version numbers and implementation details are provisional.
- **Application ID and signing — provisional.** The debug build uses `com.folderfind.app`. No final publishing identity was selected. Changing the ID creates a separate app installation. Changing signing keys can prevent in-place updates. Preserve the current install until a migration or backup plan exists.

## 0.3.0 camera and photos · 20 December 2026

- **Owner approved and implemented.** One optional camera photo per folder or document, rear camera with autofocus and flash toggle where available, JPEG quality 85 with a maximum long edge of 2048 pixels and a 320-pixel thumbnail limit. Gallery import is deferred. Check the quality of small labels on a real phone.
- **Implemented engineering choice.** Android CameraX captures in memory. Re-encoding the pixels avoids copying camera metadata. A dedicated Android Keystore key protects both image sizes using AES-256-GCM. Each file has its own random initialization vector. Authentication binds the file to its ID and size variant.
- **Implemented engineering choice.** Schema v1 keeps the existing nullable picture field. Legacy illustration names remain valid. New references use `photo:v1:<uuid>`. Use photo prepares two encrypted private files. Save verifies both before committing the reference. Cancel discards drafts, and replacement or deletion removes unreferenced files after commit. Startup retries cleanup against the successfully opened catalog.

## Built-in illustrations · 20 December 2026

- **Owner requested, implemented in 0.3.0+4.** The image picker offers built-in drawings alongside camera capture. This revises the camera-only choice above. Folders offer nine illustrations, including three wardrobe colours. Documents offer the paper illustration. Only **Take photo** asks for camera access. Gallery import remains deferred.
- **Storage unchanged.** Reuse the existing asset names. Selecting an illustration requires no new photo files. A saved camera photo is removed only after its replacement is committed.

## Android startup · 20 December 2026

- **Implemented in 0.3.0+5.** The old night theme supplied a plain black window. Use a single teal launch background and the existing app icon in both device themes. Android 12+ receives explicit splash resources. Flutter shows a loading indicator until the encrypted catalog opens. There is no minimum splash duration and no change to key handling or storage.
- **Performance check.** Use a locally signed ARM64 profile build to measure startup on the phone. Keep debug builds for development and tests. Record build mode alongside timing. A profile build is not a publishing decision.

## App lock and privacy · 20 December 2026

- **Owner approved for 0.4.0.** App lock starts off. Lock immediately when leaving or locking the phone. Hide recent-apps content in both modes and block capture while protected. Use Android biometrics or device PIN, pattern or password. Require verification to disable. No separate PIN. Without a device lock, warn and offer Android settings before enabling.
- **Implemented engineering choices, initial Android 14 walkthrough passed.** A private, backup-excluded marker stores the opt-in. The authenticated session stays in memory. AndroidX Biometric and Android’s credential screen handle verification. Removing the phone credential after opting in requires setting one again and verifying. Catalog encryption and photo keys stay independent.
- Android 13+ uses the recent-apps screenshot control. Earlier systems keep the secure window flag on in both modes to avoid snapshot timing gaps. Camera protection remains always on. Leaving protected capture cancels the unaccepted shot. Ordinary capture and permission prompts preserve the session. The native lock screen keeps Flutter routes and drafts alive while the process survives.
