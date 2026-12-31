# Test record for Miago 1.1 (7)

Run on 2026-12-29 with Xcode 27.3 (27C47) on macOS 27.3.1, against branch `claude/project-thread-xyhg5k`. 1.1 is built on the code of 1.0 (5), the last build on TestFlight.

## Results

| Command or check | OS | Result |
|---|---|---|
| `xcodegen generate` | | Project created, no difference to the committed one |
| `(cd Packages/MiagoKit && swift test)` | macOS 27.3.1 | 163 passed |
| `(cd Packages/PetStudio && swift test)` | macOS 27.3.1 | 17 passed |
| `xcodebuild -project Miago.xcodeproj -scheme Miago -destination 'platform=iOS Simulator,name=iPhone 17 Pro' test` | iOS 27.3 | `TEST SUCCEEDED`, exit code 0: 255 app, 163 engine and 17 3D pet unit tests, and 135 XCTest cases with 0 failures and 8 skipped |
| The same tests in three parts, without the on-demand tools | iOS 26.2 | All passed: 255 app, 163 engine and 17 3D pet unit tests, and 128 XCTest cases with 0 failures and 1 skipped |
| Duo audit of the 15 new or changed screens, folded | iOS 27.3 | No layout fault |
| Duo audit of 9 of them, unfolded tall and wide, folded sideways, and folded in Chinese | iOS 27.3 | One fault found and fixed: the pet room's button crossed the fold |
| Install 1.1 over a store written by 1.0 (5) | iOS 26.2 | 3 pets and 6 memories kept, 3D pets made and saved |

The destination name in the third command exists only when a simulator called "iPhone 17 Pro" is on the newest installed runtime. This Mac had one on iOS 26.2 only, so one was created for iOS 27.3, set to English like the other test simulators.

The two full test runs used the released code, commit `162fa1c`. The Duo audit and the upgrade check ran on earlier commits of the same day; the later changes were the fur budget, the speech fallback, class cleanup, and Today and the pet room at large text sizes.

Skipped tests are tools that run only on demand: the Duo audit, the device tour, the geometry sweep, the TestFlight install tests and the live dictation test.

## Same photo, simulator result

![Photos and the 3D pets made from them](images/figure-1.1.jpg)

Mochi and Biscuit are the sample pets. The two Labradors were made with the same pet profile, so every difference comes from the photo. Photo sources and licences are in [Tools/PetFigure/Fixtures/SOURCES.md](../Tools/PetFigure/Fixtures/SOURCES.md) and in the app's licence screen.

## What the new tests cover

- **Diary:** write, read, edit, delete, mood, questions, looking back (`DiaryTests`, `DiaryUITests`, `MiagoKitTests/DiaryTests`).
- **Dictation:** live text in both languages, editing before saving, refused microphone, refused speech recognition, recogniser unavailable, typing while listening (`DictationTests`, `DiaryUITests`).
- **No recording kept:** no sound file appears after dictation, and no source file uses an API that writes sound (`RecordingIsNeverKeptTests`).
- **3D pet:** success for cats and dogs, two pets of one breed, each reason for refusing a photo, cancel, remake, remove, damaged data, Reduce Motion, VoiceOver text (`PetStudioTests`, `FigureTests`, `FigureUITests`).
- **Data:** backup format 2, restoring format 1, Undo, and opening the 1.0 (5) store (`DataExportTests`, `UpgradeTests`).

## Existing tests that changed, and why

- `SmokeTests`: the schema has one more model.
- `DataExportTests`: the backup format is 2, so "newer than supported" is now 3; the full pet also has a 3D pet and a mood.
- `CareUITests/testSkippingADoseWithAReason`: scrolls its row clear of the tab bar before tapping. On iPhone Air the bar covered it.
- `OnboardingUITests/testChooseFromLibraryUsesSystemPickerWithoutPermissionPrompt`: taps the photo by position, because iOS 26 reports photos in the system picker as not hittable.

No test was removed, skipped or made less strict.

## Faults found while testing 1.1, all fixed

- Delete all data crashed Today, which read the photo of a deleted pet.
- iOS 26: the "open in 3D" button did not react; the keyboard stayed up after a question and covered the button below an emergency answer; bottom bars turned dark over dark photos.
- iOS 26: freeing the router outside a Swift task aborted in the system's concurrency runtime. It was seen only inside XCTest.

## Not tested

The owner decided that 1.1 ships without a run on a physical iPhone. These parts have only been checked as described:

- **Photo analysis on an iPhone.** The simulator cannot run Apple's Vision requests. The same code ran on this Mac, and simulator runs read those recorded results.
- **Real speech.** The simulator has no speech model. The permission prompts, the microphone start, the failure message and keeping the typed text were checked with the real recogniser; the text itself with a scripted one.
- **Drawing speed, heat and battery** on an iPhone. The app draws less fur when a phone cannot keep up.
- **iCloud sync** of the new data. See "CloudKit" below.
- The full Duo audit of all screens in all eight postures, and accessibility text sizes beyond Today, the pet room, the diary page, the 3D pet sheet and the story, which were looked at in dark mode with extra-large accessibility text.

## CloudKit

1.1 adds the record type `CD_PetFigure` and the fields `CD_moodRaw` and `CD_promptID` on `CD_Memory`. They must be deployed to the production schema before iCloud sync can carry them. TestFlight builds use the production environment. Until then, records with the new data are expected not to sync, and other records in the same upload may wait with them. UNVERIFIED: this was not tried. Data on the phone is not affected, and sync is off unless the owner turned it on.

## Release

- Archived from commit `162fa1c`, version 1.1, build 7. The highest build on TestFlight before it was 1.0 (5).
- Uploaded on 2026-12-29 at 17:38 (UTC+8) with `xcodebuild -exportArchive`, for internal testing only (`testFlightInternalTestingOnly`). Xcode reported "Upload succeeded".
- TestFlight's email "Miago 喵狗 1.1 (7) for iOS is now available to test." was sent at 17:40. The App Store Connect website was not opened, and the build was not installed on a phone.
- Not submitted to external testing or App Store review.

The first export stopped with "Copy failed" because Homebrew's `rsync` came first in `PATH` and does not work with the system `rsync` that Xcode calls. Run the export with `PATH=/usr/bin:/bin:/usr/sbin:/sbin`.

## Build 8: body scan with LiDAR

Run on 2026-12-29 on commit `a108af3`, the code that was uploaded.

| Command or check | OS | Result |
|---|---|---|
| `xcodegen generate` | | Project created, no difference to the committed one |
| `(cd Packages/MiagoKit && swift test)` | macOS 27.3.1 | 163 passed |
| `(cd Packages/PetStudio && swift test)` | macOS 27.3.1 | 29 passed |
| `xcodebuild -project Miago.xcodeproj -scheme Miago -destination 'platform=iOS Simulator,name=iPhone 17 Pro' test` | iOS 27.3 | `TEST SUCCEEDED`, exit code 0: 265 app, 163 engine and 28 3D pet unit tests, and 140 UI test cases with 0 failures and 8 skipped |
| The same tests in three parts, without the on-demand tools | iOS 26.2 | All passed: the same unit tests, and the UI tests with 0 failures and 1 skipped |

New tests: `BodyScanTests` in PetStudio (measuring computed bodies that move, limits, missing parts, disagreement, coat position, how the phone is held) and in the app (camera refused, pause, unsteady, saving, removing, remaking, backup), and `BodyScanUITests` (both entry points in both languages, refused camera, unsteady pet, sideways, large text, no scanner).

A first full run on iOS 26.2 found that legs were counted as part of the body from slanted views, so some scans of a pet standing still were refused. This was fixed and everything was run again. No earlier test was changed for this build.

**Not tested: a real scan.** No LiDAR iPhone was available, and the simulator has no camera. The ARKit connection has only been compiled. Depth images in the tests are computed from bodies of known shape. The owner will test on a supported iPhone.

Archived as version 1.1, build 8, and uploaded on 2026-12-29 at 19:47 (UTC+8), for internal testing only. TestFlight's email "Miago 喵狗 1.1 (8) for iOS is now available to test." was sent at 19:50. The build was not installed on a phone and not submitted for any review.

## Build 9: fixes from pull requests 2 and 3

Run on 2026-12-31 on commit `eb4b307`, the code that was uploaded: `main` after pull requests 1, 2 and 3 (`8f61eea`), with only the build number raised.

| Command or check | OS | Result |
|---|---|---|
| `xcodegen generate` | | Only the build number changed in the project |
| `(cd Packages/MiagoKit && swift test)` | macOS | 163 passed |
| `(cd Packages/PetStudio && swift test)` | macOS | 29 passed |
| App unit tests | iOS 27.3 and iOS 26.2 (English) | 270 passed on each |
| UI tests, split over five simulators, without the on-demand tools | iOS 26.2, 27.0 and 27.3, one of them the iPhone Duo | 134 passed, 1 skipped (live dictation) |

Each UI test ran on one of the simulators, not on every system version.

The iOS 26.2 simulator in the split is set to Chinese. The unit tests compare English sentences, so there they failed with 369 issues, the same number as for pull request 2, and `testShareButtonOffersTheVetSummaryPDF` failed because it expects an English file description. Both passed on the iOS 26.2 simulator set to English. No test was changed.

The Duo audit was not repeated. The fixes were not tried on a physical iPhone; dictation was tested with a scripted recogniser and the body scan with computed depth images.

Archived as version 1.1, build 9, and uploaded on 2026-12-31 at 10:15 (UTC+8), for internal testing only. Xcode reported "Upload succeeded". It was not submitted for any review, and the CloudKit production schema was not touched.
