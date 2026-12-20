# FolderFind for Android

Product requirements · Draft v0.4

FolderFind helps people find original paper documents at home. They record where each paper lives, then search by name or by a detail they remember. Photos of the storage locations help them recognize what to open.

The app works offline on one Android phone without an account. A name is enough to create a folder or to list a document inside it.

## Product overview

### Who the pilot serves

Someone who organizes household paperwork may know exactly which certificate they need but forget where they filed it months ago. The pilot tests whether they can get from a search result to the paper in their hand.

### One bedroom, three wardrobes

Meera’s 10th Marksheet

- **Location** Bedroom → Brown Wardrobe → Upper Left Shelf → Blue File
- **Wardrobe photo** Meera includes the window beside the wardrobe so she can distinguish it from the other two.
- **Blue File** The cover has a white label. Inside are Meera’s 10th Marksheet, 12th Marksheet and school leaving certificate.
- **Document photos** Meera lists all three papers without photographing any of them.

### How Meera finds the original

- **Record** Meera creates the folders in order, photographs the wardrobe and file, then enters the three document names together.
- **Search** Months later, she types “10th” on Home and opens the matching document.
- **Retrieve** She enlarges the wardrobe photo, recognizes the window, opens the upper left shelf and checks the file label against the cover photo.

### Scope of this iteration

Users can also start with Blue File alone. The pilot supports renaming and editing, but folders and documents stay under their original parents. Show the location before saving so users can check it.

## Organize folders and documents

### Create a folder

- **Location** Add folder on Home creates a top-level folder. Inside a folder, it creates a subfolder. Show the current location above the name field. Allow any number of levels without requiring a room or category.
- **Details** Require a name. Offer a description, one photo and a choice of icons such as a room, wardrobe, drawer, box, file, bag or locker. Icons have no effect on what a folder can hold.
- **Contents** Allow empty folders and any mix of subfolders and documents. Show the two groups separately. Count only immediate contents, so a shelf with one file containing three papers shows one folder and zero documents.

### Register documents inside a folder

- **Add document** Require only a name. Offer notes and one optional photo. A document belongs to exactly one folder and cannot contain other records.
- **Add multiple documents** Accept one name per line. Trim spaces, skip blank lines and show the count on the save button, for example “Save 3 documents”. Disable Save when there are no names.
- **Save together** Create a separate record for each name, including repeated names. If saving fails, keep the input for retry and save none of the batch. Let users add notes and photos individually later.

### Edit or delete

- **Edit** Allow changes to names, descriptions, icons, notes and photos where applicable. Renaming a folder updates every path below it. Editing does not change the parent.
- **Delete document** Show the name and full location before asking for confirmation. Cancel preserves the document and photo.
- **Delete folder** Allow deletion only after confirmation and only when empty. If it contains anything, show what remains and offer to open the folder. Never delete a whole branch.

## Find the original

### Start from Home

- **Home** Put global search at the top. Show Add folder and top-level folders below it. Offer grid and list views with a photo or folder icon beside each name.
- **Browse** Open a folder to see its contents. Tap any folder in the displayed path to jump to that level. Android Back returns to the previous view.
- **Search** Match partial words at any depth, ignoring case. Search folder names, descriptions, document names and notes. Rank exact document names first. Show the matching excerpt for a description or note.
- **Results** Show the name, full path and available thumbnail for each match. Keep identically named records separate. For no matches, offer Clear search and Browse folders.

### Follow the visual location trail

- **Open a result** A folder result opens its contents. A document result opens its name, notes and optional image, followed by “Where to find it”. Show this same view when opened through browsing.
- **Show each step** List every folder vertically, from the top level to the folder holding the paper. Pair each name with its own photo or icon. Include every step even when the document has no image.
- **Inspect a location** Tap a thumbnail to enlarge it and close it to resume at the same step. Tap a folder name to browse it. View folder contents opens the immediate folder and highlights the document.

### Take an optional photo

- **Camera** Ask for permission only when the user taps Add photo. If denied, offer Android settings and keep the form usable. Allow preview, retake, replacement and removal. Cancelling a retake preserves the saved photo.

For similar wardrobes, include a nearby landmark. For files, show the cover or label. Explain that photos of papers can expose personal details. Never require an ID number.

## Privacy and pilot criteria

### Protect household records

- **Local storage** Encrypt the database, photos and thumbnails in app-private storage. Exclude them from automatic backups, the gallery and logs. Delete associated images and thumbnails when a record or photo is removed.
- **App lock** When enabled, require device authentication on reopening. Hide content in the recent apps preview. If there is no device screen lock, explain the risk and offer a link to set one up.
- **Before the first save** Explain that the pilot keeps the only copy on this phone. Losing the phone or uninstalling FolderFind can erase the entire index.

### Checks before the pilot

- **Offline entry** Deny camera access in airplane mode. Save a name-only folder, add three names with a blank line, restart and verify three records. Search for a word added to the folder description.
- **Retrieval** Create two “Passport” entries in different files. Search “PASS”. Confirm both paths, enlarge a wardrobe photo and verify icon fallback on an unpictured shelf. Replace one photo and check the other record.
- **Edits and deletion** Rename an ancestor and verify the new path after restart. Block deletion with a child folder or document present. Test cancellation, then confirm deletion of an empty folder.
- **Privacy and recovery** Test lock, background masking, gallery exclusion and photo cleanup on Android. Verify no data leaves the phone. Interrupt a bulk save and check that either all or none of the names persist.

### Proposed targets for ten Android users

- **Setup** At least eight participants create a wardrobe, a shelf inside it and a file on that shelf, add a wardrobe photo and register three papers in two minutes without help.
- **Retrieval after one week** At least nine identify the correct wardrobe, shelf and file within 15 seconds and retrieve the paper within two minutes of starting. Use three similar wardrobes and a document without a photo.
- **Review** Record time to identify the location and time to retrieve the paper separately. Investigate search failures, unclear photos and inaccurate filing. Ask when participants needed to change a location.

## Android architecture

Build one offline Android application in Flutter and Dart. The pilot needs no backend, sign-in or network connection. Keep the database independent of the screen layout.

### Technology choices

- **Interface** Use Material 3 components and Android back navigation. Give each photo a label based on its folder or document name. Keep text labels visible alongside icons.
- **Navigation and state** Use GoRouter for Home, folder, document, search and settings screens. Route by stable IDs. Use Riverpod to update paths, search results and counts after edits.
- **Storage** Use Drift with SQLite and an encryption-capable driver. Store encrypted photos and thumbnails in private files and keep references in the database. Protect keys with Android Keystore.
- **Device access** Use Android system authentication with biometrics and device credential fallback. Isolate camera and authentication code behind platform adapters.

### Two record types

- **Folder** Store a stable UUID, name, optional parent folder ID, description, icon and photo reference. A missing parent means top level. Document records have their own UUID, a required folder ID and name, optional notes and a photo reference.
- **Location** Resolve parent links to build the full path and load each folder’s thumbnail. Keep the parent fixed during editing. This structure preserves the option to support moves later.
- **Feature organization** Group code by feature using MVVM. Views render state and send actions to view models. Domain use cases validate names, enforce folder rules and call repository interfaces.
- **Data integrity** Repositories handle writes. Save each batch in a transaction. Recheck that a folder is empty at deletion and enforce foreign keys so a document can never lose its parent. Refresh affected views after commit.

## Delivery roadmap

The Android pilot tests whether people can register paperwork quickly and find it a week later. Encrypted export and restore are the next priority before wider release.

### Phase 1 — Offline Android pilot

- **Build** Deliver nested folders, single and bulk entry, optional photos, icons, editing, safe deletion, search, the visual location trail and app lock.
- **Verify** Run the offline, retrieval, editing and privacy checks on physical Android phones with and without biometrics. Test both a single file and a deep hierarchy.
- **Pilot** Run the ten-person study. Review the setup and retrieval targets before expanding access. Resolve data loss, incorrect paths and privacy failures before release.

### Phase 2 — Backup before wider release

- **Export and restore** Let users save a password-protected, encrypted archive of folders, documents, notes, icons and photos. Restore it on another Android phone without an account.
- **Verify** Compare paths, record counts and images after restoring. A wrong password, damaged archive or interrupted import must leave the existing index unchanged.

### Later — Changes to physical storage

- **Moves** Use pilot feedback to prioritize moving a single document or a folder with all its contents. The pilot has no Move action, destination picker or move undo.
- **Future checks** Preserve record identities and photos, prevent circular folder paths and verify search updates. Test recovery from interrupted moves before enabling them.

### Future options

- **Sharing and platforms** Consider optional sync and invite-only family sharing after local recovery works reliably. Keep offline use available. Decide separately whether to support iOS.
- **Capture and search** Consider text recognition, suggested names, natural language search and expiry reminders. Let users review suggestions and keep manual entry available.
