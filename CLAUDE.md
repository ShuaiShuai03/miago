# Miago

Native SwiftUI iOS app that helps owners care for a cat or dog through its whole life. Product decisions are in `docs/decisions.md`; research is in `docs/`.

## Layout

- `project.yml` is the source of truth for the Xcode project. Run `xcodegen generate` after adding, moving or deleting files, then commit the regenerated `Miago.xcodeproj`.
- `Miago/App` app entry, settings, persistence, root navigation.
- `Miago/DesignSystem` colour, type and spacing tokens and reusable components. Screens use these and never hard-code colours, fonts or radii.
- `Miago/Models` SwiftData models. They must stay CloudKit-compatible: every property has a default or is optional, relationships are optional with an inverse, no unique constraints.
- `Miago/Services` breed classification, notifications, export.
- `Miago/Features/<Area>` screens, one folder per area: Onboarding, Today, Health, Care, Journey, Profile, Settings.
- `Packages/MiagoKit` pure Swift logic with no UI or persistence: nutrition, life stages, health assessment, symptom triage, treatment schedules, reminder engine, references. It returns typed values, never user-facing sentences; the app turns them into localised text.
- `MiagoTests` unit tests hosted by the app. `MiagoUITests` drives the main flows.
- `Tools/BreedModel` scripts that build the dataset and train the breed classifier.

## Rules

- No comments in code: no inline, block or documentation comments and no commented-out code. Explain in commit messages or docs instead.
- Deployment target is iOS 26.0. Anything newer (for example the iPhone Duo fold APIs from iOS 27.1) is gated with `#available`.
- The app target uses Swift 6 with main-actor default isolation. `MiagoKit` types are `Sendable` value types.
- Every user-facing string is localisable (`Text("…")`, `String(localized:)`), in English and Simplified Chinese. Use `Text(verbatim:)` only for user data.
- Layouts must adapt to width: nothing assumes a 393 pt screen. They must work on the iPhone Duo folded (466×678 pt) and unfolded (669×951 pt), in both orientations, and at accessibility text sizes.
- Medical reminders (medicines, vaccines, deworming) and snacks stay separate in data, UI tone and notification urgency.
- Health output is guidance with a cited source, never a diagnosis, and never suggests medicines or doses.
- No API keys, no network calls for AI. Secrets never go in source, history or the bundle. Local signing settings live in the ignored `Config/Signing.local.xcconfig`.
- Never weaken or skip a test to make a change pass.

## Commands

```sh
xcodegen generate
xcodebuild -project Miago.xcodeproj -scheme Miago -destination 'platform=iOS Simulator,name=Miago iPhone 17 Pro' -derivedDataPath .build/dd build
xcodebuild -project Miago.xcodeproj -scheme Miago -destination 'platform=iOS Simulator,name=Miago iPhone 17 Pro' -derivedDataPath .build/dd test
(cd Packages/MiagoKit && swift test)
```

UI tests launch the app with `-MiagoInMemory` and optionally `-MiagoSeed sample`, which uses an in-memory store and separate settings.
