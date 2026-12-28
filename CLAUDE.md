# Miago

Native SwiftUI iOS app that helps owners care for a cat or dog through its whole life. Product decisions are in `docs/decisions.md`; research is in `docs/`.

## Layout

- `project.yml` is the source of truth for the Xcode project. Run `xcodegen generate` after adding, moving or deleting files, then commit the regenerated `Miago.xcodeproj`.
- `Miago/App` app entry, settings, persistence, root navigation.
- `Miago/DesignSystem` colour, type and spacing tokens and reusable components. Screens use these and never hard-code colours, fonts or radii.
- `Miago/Models` SwiftData models. They must stay CloudKit-compatible: every property has a default or is optional, relationships are optional with an inverse, no unique constraints.
- `Miago/Services` breed classification, notifications, export. `Miago/Services/Model` holds the AI model service, the Siri AI and OpenAI-protocol clients, provider settings and the Keychain store.
- `Miago/Features/<Area>` screens, one folder per area: Onboarding, Today, Health, Care, Journey, Profile, Settings, Ask.
- `Packages/MiagoKit` pure Swift logic with no UI or persistence: nutrition, life stages, health assessment, symptom triage, treatment schedules, reminder engine, references. It returns typed values, never user-facing sentences; the app turns them into localised text.
- `MiagoTests` unit tests hosted by the app. `MiagoUITests` drives the main flows.
- `Tools/BreedModel` scripts that build the dataset and train the breed classifier.

## Rules

- No comments in code: no inline, block or documentation comments and no commented-out code. Explain in commit messages or docs instead.
- Deployment target is iOS 26.0. Anything newer (for example the iPhone Duo fold APIs from iOS 27.1) is gated with `#available`.
- The app target uses Swift 6 with main-actor default isolation. `MiagoKit` types are `Sendable` value types.
- Every user-facing string is localisable (`Text("…")`, `String(localized:)`), in English and Simplified Chinese. Use `Text(verbatim:)` only for user data.
- Layouts must adapt to the space they are given: nothing assumes a 393 pt screen, a top status bar or a bottom tab bar. The iPhone Duo is the priority device. Measured on a physical Duo (iOS 27.3.1), content area inside the safe area:
  - folded, portrait: 382×644 pt (window 466×678; an 84 pt system strip on the trailing edge holds the status items and a vertical icon-only tab bar; no top inset); compact width, regular height
  - folded, landscape: 594×432 pt (strip on the leading or trailing edge); compact width, compact height
  - unfolded, tall: 669×835 pt (window 669×951; 82 pt top inset, normal bottom tab bar); regular width and height
  - unfolded, wide: 867×635 pt (window 951×669; trailing strip with vertical tab bar); regular width and height
  Respect safe-area insets on every edge, keep heights flexible (hero images shrink when the height is compact), use one column below 600 pt of content width and two columns from 600 pt, and test at accessibility text sizes.
- Medical reminders (medicines, vaccines, deworming) and snacks stay separate in data, UI tone and notification urgency.
- Health output is guidance with a cited source, never a diagnosis, and never suggests medicines or doses.
- The language model is Siri AI (Apple's system model through Foundation Models) by default, or a provider the owner adds that speaks the OpenAI API protocol. Miago ships no API key: a provider's key is typed in on the phone and kept in the Keychain. The model only words, answers and drafts; health results, citations and vet warnings still come from `MiagoKit`, and model text is labelled as AI-generated. Secrets never go in source, history or the bundle. Local signing settings live in the ignored `Config/Signing.local.xcconfig`.
- Never weaken or skip a test to make a change pass.

## Commands

```sh
xcodegen generate
xcodebuild -project Miago.xcodeproj -scheme Miago -destination 'platform=iOS Simulator,name=Miago iPhone 17 Pro' -derivedDataPath .build/dd build
xcodebuild -project Miago.xcodeproj -scheme Miago -destination 'platform=iOS Simulator,name=Miago iPhone 17 Pro' -derivedDataPath .build/dd test
(cd Packages/MiagoKit && swift test)
```

UI tests launch the app with `-MiagoInMemory` and optionally `-MiagoSeed sample`, which uses an in-memory store and separate settings.

## Building screens

- The approved design is the Figma prototype. Screens match its layout, wording, hierarchy and tone. Each screen is one file in its `Miago/Features/<Area>` folder; the view names and initialisers are fixed by `Miago/App/RootView.swift`.
- Use the design system only: `ScreenScroll`, `ScreenSection`, `GroupLabel`, `SheetScaffold`, `bottomActions`, `miagoCard()`, `RowGroup` + `ListRow`, `BannerView`/`Banner.View`, `Chip`, `IconTile`, `CheckCircle`, `RingProgress`, `CitationRow`, `SourceLine`, `WhyLine`, `EmptyStateView`, `SkeletonBlock`, `MiagoField`, `FlowLayout`, `PetAvatar`, `PetContextRow`, `HeroPhoto`, `PhotoView`, button styles `.miagoPrimary/.miagoSecondary/.miagoTonal/.miagoMedical/.miagoDestructive/.miagoPlain/.miagoSmall`, `Tone`, `Space`, `Radius`, fonts `.m…`, colours `.m…`. Add a component to `DesignSystem` only when two areas need it.
- Tone: medical is teal (`Tone.medical`) and time-sensitive; snacks are amber (`Tone.caution`) and quiet; routine is the apricot accent; rose (`Tone.urgent`) is only for "see a vet now"; dusk lavender (`Tone.memorial`) is for comfort care and remembrance, with gentler wording.
- Navigation: `@Environment(AppRouter.self)`; `router.push(.route)`, `router.present(.sheet)`, `router.replaceSheet(with:)`. Sheets close with `@Environment(\.dismiss)`.
- Current pet: `@Query(sort: \Pet.sortIndex) var pets`, `@Environment(AppSettings.self) var settings`, `CurrentPet.resolve(pets, settings: settings)`. Screens show an `EmptyStateView` when the data they need is missing.
- Data: SwiftData through `@Environment(\.modelContext)`. Set the child's `pet` (or `treatment`) and insert it. Display values through `Fmt` and the label extensions in `Services/Formatting.swift`; weights respect `settings.weightUnit`.
- Logic comes from `MiagoKit`; screens turn its typed results into sentences. No health thresholds, schedules or reminder rules in views.
- Width-adaptive, Dynamic Type through accessibility sizes, dark mode, VoiceOver labels on icon-only controls, 44 pt touch targets. Main controls get an `accessibilityIdentifier` named `area.element` for UI tests.
- Debug launch arguments for checking a screen: `-MiagoInMemory -MiagoSeed sample|cat|puppy|senior`, `-MiagoPet <name>`, `-MiagoTab today|health|care|journey`, `-MiagoCareSegment medical|snacks|routine`, `-MiagoOpen <route>` or `-MiagoOpen sheet:<name>` (names are in `Miago/App/DebugLaunch.swift`), `-MiagoBreedOutcome match|mixed|unclear|failed`, and the system `-AppleLanguages (zh-Hans)`.
- Engine bridge (`Miago/Services/PetEngine.swift`): `pet.profile`, `pet.reminderInput()`, `pet.assessmentInput()`, `pet.todayPlan()`, `pet.lifeStageResult()`, `pet.lifeStageLabel()`, `pet.journey()`, `pet.energyEstimate()`, `pet.treatAllowance()`, `pet.snackDay()`, `pet.contextLine(settings:)`, `treatment.schedule/course/nextDue()/doseSummary`, `routine.schedule/title`. Mutations go through `CareActions` (`logWeight`, `logActivity`, `markDone`, `undoDone`, `logDose`, `logSnack`, `snooze`, `addSuggestedRoutines`, or `CareActions.saved(context)` after any other change) so notifications are rescheduled. Reminder wording comes from `ReminderText` (`title`, `symbol`, `why`, `explanation`, `originText`, `vaccineStepTitle`); reference wording from `Reference.detail` / `.shortCitation`. The engine API guide is `Packages/MiagoKit/README.md`.
- AI model: `@Environment(ModelService.self)`. `model.isReady`, `model.modelName`, `model.readiness`; `await model.run(ModelTask, allowedNames:)` returns screened text, `model.explain(...)` caches an assessment explanation for the session, `model.ask(...)` answers a question or returns the triage result when the question holds a warning sign. Screens show model text through `ModelTextCard` (chip that names the model, working, failed and left-out states), `ModelOffCard` when no model is ready, `DraftCaptionRow` and `DraftNoteCard` for drafts. Model text is always labelled with `ModelChip`, is never shown before `ModelOutputScreen` has screened it (so it is not streamed to the screen), and never replaces a rules result. Build record lines for prompts with `PetRecordText`. Provider settings live in `ModelSettings` (UserDefaults; the key goes through `ProviderKeyStore` to the Keychain). Debug launch arguments: `-MiagoModel stub|off|fail|dose|slow|real` (in-memory launches default to `stub`), `-MiagoModelProvider selected|listed|unconsented`.
- Do not put an `accessibilityIdentifier` on a container whose children have their own: the container's identifier replaces theirs and UI tests cannot find the buttons inside.
- Two-page layout (approved for the unfolded iPhone Duo; on by default in regular width, `-MiagoSinglePage` turns it off): tab roots and content-heavy detail screens use `ScreenPages(header:leading:trailing:)` instead of `ScreenScroll`, putting the sections that belong together on the leading and trailing pages (in compact width it renders as one column in that order: header, leading, trailing). The header sits at the top of the leading page, so nothing spans the fold. Onboarding steps get the same pages through `OnboardingStepLayout` (content on the leading page, aside on the trailing page). Use `style: .fixedLeading` only when the leading page is a photo or summary that should stay put. Short forms and sheets use `ScreenScroll`/`SheetScaffold`.
- Never lay a view out at a width or height that was measured earlier and stored in state (`onGeometryChange` into `@State`, then `.frame(width:)`): a momentarily larger size gets locked in and the screen stays too wide after a rotation or fold. Use the measurement only as an upper bound (`.frame(maxWidth:)`) or read the size where it is used (`FoldReader`).
- Horizontal scrollers stay clipped to the page (no `scrollClipDisabled`), or they draw under the system strip. Small text links in section headers use `.buttonStyle(.miagoHeaderLink)` for a 44 pt tap area. `bottomActions` puts its buttons side by side when the height is compact.
- Toolbar buttons that must stay reachable carry an icon as well as a title. On the Duo's outer screen the toolbar is a vertical strip: an icon item lives in the strip, a text-only item stays in the title bar and scrolls away with it. `SheetScaffold` does this for its confirm button through `SheetConfirmLabel` (a checkmark in the strip on the Duo, the title elsewhere).
- iPhone Duo checks: nothing may depend on a top status bar or a bottom tab bar being present; hero images use a flexible height and shrink when `verticalSizeClass` is compact; bottom buttons use `bottomActions`; find tabs in UI tests with `app.buttons["Today"]`, not `app.tabBars`.
- UI tests: `XCTestCase` subclasses mark each test method `@MainActor`. Go back with `app.tapBack()` (on the Duo the Back button is in the strip, not in a navigation bar), close a date or time picker with `app.dismissPopover(thenTouch:)`, and scroll to a control with the file's `scrollTo`, which waits for it to stop moving and lifts it clear of the bottom button bar before the tap (helpers are in `MiagoUITests/UITestSupport.swift`). Swipe and take coordinates on `app.surface` (the app's window), never on `app` itself: on the Duo's inner display a swipe on the application element is not delivered.
- iPhone Duo audit (run before every build that ships): on the `Miago iPhone Duo` simulator (device type `iPhone-Duo`, iOS 27.1), `MiagoUITests/DuoAuditUITests/testAuditEveryScreenInEveryOrientation` opens every screen with the `audit` seed, saves a screenshot and reports anything off-screen, under the system strip, across a vertical fold or with a tap target under 28 pt. It runs once per posture: set `TEST_RUNNER_MIAGO_AUDIT=<label>`, and `TEST_RUNNER_MIAGO_AUDIT_SCREEN=1` when unfolded (screen 0 is the outer display, 1 the inner). Optional: `TEST_RUNNER_MIAGO_AUDIT_ONLY=<names>`, `TEST_RUNNER_MIAGO_AUDIT_LANGUAGE=zh-Hans`, `TEST_RUNNER_MIAGO_AUDIT_TEXT_SIZE=<UIContentSizeCategory name>`. Cover folded and unfolded in portrait, upside down and both landscapes (eight runs), and read the screenshots as well as the report. `testLivePostureChanges` (`TEST_RUNNER_MIAGO_LIVE=<label>`) keeps one screen open and captures it each time the posture changes, to catch layouts that do not recover after a rotation or fold.
- Posture of the Duo simulator is changed from Device Hub (`/Applications/Xcode.app/Contents/Applications/DeviceHub.app`): Device > Orientation rotates it, the Closed / Partially Open / Open buttons under the device fold it. `XCUIDevice.shared.orientation` and `xcrun devicectl device orientation set` do not rotate it. Never power a display off with `simctl io … screenConfig`: it crashes SpringBoard in a loop.
