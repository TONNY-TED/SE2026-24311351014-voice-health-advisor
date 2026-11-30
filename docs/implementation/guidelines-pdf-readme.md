# Guidelines (bundled PDF) — implementation README

## 1. What this feature does

Adds a **Guidelines** section that opens the official *Malawi Standard Treatment
Guidelines (6th Edition, 2023)* PDF that ships inside the app.

- **Guidelines hub** — one **Guidelines** entry (bottom navigation and app bars)
  asks the user to choose **Guidelines PDF** or **Guidelines Book**.
- **Landing page** — title, short description, full citation, disclaimer and two
  actions: **Open PDF in this app** (in-app viewer) and **Open PDF in another
  app**.
- **In-app viewer** — pinch-to-zoom, vertical page scrolling, `Page X of 559`
  indicator, previous/next page, jump-to-page (type a page and press the
  keyboard action or the **Go** button), and a citation/disclaimer dialog.
- **Continue reading** — remembers the last viewed page and offers
  `Continue from page X` on the landing page.
- **Fully offline** — the PDF is an app asset; no network access is required.

The PDF file is **never edited, cropped or regenerated** by the app.

---

## 2. Files added / changed

| File | Purpose |
| --- | --- |
| `assets/guidelines/MSTG_6th_Edition_2023.pdf` | Bundled source PDF (4.19 MB). |
| `lib/constants/guidelines_constants.dart` | Single source of truth for citation, short citation, disclaimer, permission note, asset path and source metadata. |
| `lib/services/guidelines_service.dart` | Loads the asset, opens it for the viewer, copies it once to the temp directory, opens it in another app, and stores the last page. |
| `lib/screens/guidelines_hub_screen.dart` | Chooser screen: **Guidelines PDF** or **Guidelines Book**. |
| `lib/screens/guidelines_landing_screen.dart` | Landing page (description, citation, disclaimer, buttons, continue reading). |
| `lib/screens/guidelines_pdf_viewer_screen.dart` | In-app PDF viewer with page indicator and jump-to-page. |
| `test/unit/guidelines_service_test.dart` | 9 unit tests (asset load, one-time copy, errors, external open, last page). |
| `test/widget/guidelines_landing_test.dart` | 4 widget tests (citation/disclaimer, opens viewer, continue reading, no-PDF-app message). |
| `test/widget/guidelines_hub_test.dart` | 3 widget tests (both choices shown, PDF opens landing, Book opens reader). |
| `pubspec.yaml` | Adds `pdfx` and registers `assets/guidelines/`. |
| `android/app/src/main/kotlin/.../MainActivity.kt` | Native bridge: returns the cache directory and opens the PDF through a `FileProvider` content URI. |
| `android/app/src/main/AndroidManifest.xml` | Declares the `FileProvider`. |
| `android/app/src/main/res/xml/file_paths.xml` | Shares the app cache directory with the PDF viewer app. |
| `lib/main.dart` | Home screen AppBar entry: **Guidelines** (opens the hub). |
| `lib/widgets/main_shell.dart` | Bottom navigation tab **Guidelines** (opens the hub). |
| `lib/screens/knowledge_screen.dart` | Knowledge screen AppBar entry: **Guidelines** (opens the hub). |
| `lib/screens/sources_screen.dart` | Sources screen card with title, publisher, year, edition, notes and an **Open Guidelines PDF** button. |

---

## 3. Package choice

| Package | Version | Licence | Why |
| --- | --- | --- | --- |
| [`pdfx`](https://pub.dev/packages/pdfx) | `^2.11.1` | MIT | Verified pub.dev publisher, actively maintained, Android/iOS support via the platform PDF renderer, built-in `PdfViewPinch` (pinch-to-zoom + scrolling), page count and page-change callbacks. No paid licence. |

`flutter_pdfview` was also considered (MIT) but its publisher is unverified and
its documentation lists search as a future feature, so `pdfx` was preferred.

The temporary directory and the external "open in another app" action are
implemented **without extra plugins** through a tiny `MethodChannel`
(`voicehealth/pdf`) in `MainActivity.kt`:

- `getCacheDir` → returns `context.cacheDir`, where the PDF is copied;
- `openPdf(path)` → wraps the file in a `FileProvider` content URI and starts
  `ACTION_VIEW` with `application/pdf` and read permission, returning
  `opened` / `noApp` / `failed`.

This avoids `path_provider_android` 2.3.x's JNI/CMake requirement and older
plugins whose Gradle buildscripts pin a second Android Gradle Plugin. Only the
Android renderer code from `pdfx` is packaged; its large pub archive mostly
contains renderers for other platforms.

---

## 4. How it works

```
Home / Knowledge / bottom navigation
        │
        ▼
GuidelinesHubScreen  ── Guidelines Book ──▶ GuidelinesBookScreen
        │
        │ Guidelines PDF
        ▼
GuidelinesLandingScreen
   │                          │
   │ Open PDF in this app     │ Open PDF in another app
   ▼                          ▼
GuidelinesService.openDocument()      GuidelinesService.openInExternalApp()
   │                                    │
   ▼                                    ▼
PdfDocument.openAsset(...)         copy asset → cache dir (once)
   │                                    │
   ▼                                    ▼
GuidelinesPdfViewerScreen          native openPdf(path) → FileProvider URI
(pdfx PdfViewPinch)                → ACTION_VIEW (other PDF app)
```

- **Loading**: `PdfDocument.openAsset` is asynchronous. The viewer shows a
  spinner (`Opening guidelines...`) while the ~4 MB document loads, so the UI
  thread is not blocked.
- **External copy**: the asset is copied to the temporary directory only once
  per app session (and reused across sessions if the file still exists).
- **Last page**: saved through `SharedPreferences` on every page change; the
  landing page reads it and shows `Continue from page X` when `X > 1`.
- **Errors**: a missing/corrupt PDF shows `Could not open the Guidelines PDF.`
  with a **Back** button; a missing PDF app shows
  `No app on this device can open PDF files.`

---

## 5. Citation and disclaimer (single source)

All strings live in `lib/constants/guidelines_constants.dart`:

- **Full citation** — *Ministry of Health, Malawi. (2023). Malawi Standard
  Treatment Guidelines (6th ed.), incorporating the Malawi Essential Medicines
  List (MEML). Lilongwe: Ministry of Health.*
- **Short citation** — *MoH, 2023, Malawi Standard Treatment Guidelines, sixth
  Edition.*
- **Disclaimer** — *These are national treatment guidelines written for health
  workers. This app provides information only, not a diagnosis or prescription.
  See a qualified health worker, and in an emergency go to the nearest health
  facility.*
- **Permission note** — intentionally empty for now
  (`GUIDELINES_PERMISSION_NOTE`); the landing page hides the section while it is
  empty. Add the approved wording here when it is confirmed.

The same citation appears on the landing page, in the viewer's info dialog and
on the Sources screen.

---

## 6. Replacing the PDF

1. Put the new official PDF at
   `assets/guidelines/MSTG_6th_Edition_2023.pdf` (keep the same file name), or
   update `GuidelinesConstants.pdfAssetPath` / `pdfFileName`.
2. Update `printedPageCount` if the page count changes.
3. Run `flutter clean` (asset manifest) and rebuild.

Do not edit the PDF contents; only replace the file with an official copy.

---

## 7. Permissions

- No new Android permissions are required.
- The app does **not** need `INTERNET` for this feature.
- The `FileProvider` in `AndroidManifest.xml` shares only the app cache
  directory, with temporary read permission for the chosen viewer app.

---

## 8. Testing

```bash
flutter analyze lib test
flutter test test/unit/guidelines_service_test.dart test/widget/guidelines_landing_test.dart test/widget/guidelines_hub_test.dart
flutter build apk --debug
```

Covered:

- asset bytes are read and missing assets raise an error;
- the PDF is copied exactly once and reused (both within a session and across
  sessions);
- external open reports `opened`, `noApp` and `failed` correctly;
- last page round-trips through `SharedPreferences`;
- the hub offers both **Guidelines PDF** and **Guidelines Book**, and each opens
  the right screen;
- landing page shows the citation, short citation and disclaimer;
- **Open PDF in this app** navigates to the viewer (loading state, page counter);
- **Continue from page X** appears for a saved page;
- a friendly message appears when no PDF app is installed.

Widget tests inject a fake `GuidelinesService` and a pending document future, so
they do not need a device or the native PDF plugin.

---

## 9. Known limitations / future work

- No in-app full-text search yet (optional in the original brief). `pdfx`
  renders pages; text search would need a text-extraction pass or a separate
  index.
- "Open in another app" is implemented for Android. On iOS/desktop the native
  bridge is absent, so the app reports that the file could not be opened there;
  the in-app viewer still works on iOS.
- The structured "Guidelines Book" JSON reader and this PDF viewer coexist. The
  PDF is the authoritative source; the book can later be rebuilt from the same
  asset.
- On very low-end devices, the first page render after opening may take a
  moment; the loading indicator covers this.
