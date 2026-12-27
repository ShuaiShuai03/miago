# Miago

Miago (喵狗) is a native iOS app that helps owners care for a cat or dog through its whole life: preparing for and welcoming a pet, the puppy or kitten months, adult and senior years, comfort care at the end, and remembrance.

## Status

The first release is built: a native SwiftUI app for iPhone (iOS 26 or later) in English and Simplified Chinese, with all five capabilities below working on-device. It is in internal TestFlight testing. It has not been submitted to the App Store.

- Research: [docs/synthesis.md](docs/synthesis.md) ranks what owners struggle with and ties each point to a feature or to the reason it is left out.
- Decisions: [docs/decisions.md](docs/decisions.md) records the minimum iOS version, languages, on-device AI, storage and reference-data choices.
- Design: a Figma prototype of every first-release screen, with light and dark appearance, larger text sizes, iPhone Duo layouts, and empty, loading, error and permission states.

## What the first release does

1. **Breed suggestion** from a photo, with honest confidence, mixed-breed and unclear-photo outcomes, and easy correction.
2. **Health tracking** over time: weight, body condition, appetite, water, symptoms.
3. **Health check** against cited veterinary reference data, showing the data, the method and the source for every finding. It is guidance, not a diagnosis.
4. **Schedules** for medical treatments (medicines, vaccines, deworming) and, separately, for snacks.
5. **Reminders** for grooming, walks and daily care that say why they appear and can be edited, snoozed or turned off.

## Build and run

Requirements: Xcode 27.3 or later and [XcodeGen](https://github.com/yonaskolb/XcodeGen).

```sh
xcodegen generate
xcodebuild -project Miago.xcodeproj -scheme Miago -destination 'platform=iOS Simulator,name=iPhone 17 Pro' build
```

Or open `Miago.xcodeproj` in Xcode and run the `Miago` scheme.

- **No API keys.** Breed suggestions, the health check and reminders all run on the device. There is nothing to configure and nothing to keep secret in order to run the app.
- **Signing for a device.** Copy `Config/Signing.example.xcconfig` to `Config/Signing.local.xcconfig` and set your team ID and bundle identifier. That file is git-ignored. iCloud sync needs an Apple Developer Program membership; without it the app runs with local storage only.
- **Sample data.** Launch with `-MiagoInMemory -MiagoSeed sample` to get three sample pets in a throwaway store. Other debug launch arguments are listed in `CLAUDE.md`.
- **Breed model on the Simulator.** Vision runs on the CPU in the Simulator and its suggestions there are not representative. Judge breed suggestions on a device.

## Tests

```sh
(cd Packages/MiagoKit && swift test)
xcodebuild -project Miago.xcodeproj -scheme Miago -destination 'platform=iOS Simulator,name=iPhone 17 Pro' test
```

`MiagoKit` holds the rules engines (nutrition, body condition, life stages, vaccine plan, dose schedules, symptom triage, health assessment, reminder scheduling) and their tests. `MiagoTests` covers the app's own logic, including notification planning, data export and import, localisation and the breed decision rules. `MiagoUITests` drives the main flows.

The iPhone Duo is checked separately on the iPhone Duo simulator: `DuoAuditUITests` opens every screen in each posture (folded and unfolded, in portrait, upside down and both landscapes), saves a screenshot and reports anything off-screen, under the system strip or across the fold. The procedure is in [CLAUDE.md](CLAUDE.md).

## How it is built

- `Packages/MiagoKit`: pure Swift rules engines. Every health value is listed with its source and verification status in [Packages/MiagoKit/README.md](Packages/MiagoKit/README.md); the values were re-read at their primary sources in [docs/research-verified-values.md](docs/research-verified-values.md).
- `Miago`: the SwiftUI app, SwiftData storage with optional private iCloud sync, local notifications, and the Vision plus Core ML breed identifier.
- Breed model: 69 breeds, trained on openly licensed photos and released under CC BY-SA 4.0. Sources, accuracy, thresholds and limits are in [docs/breed-model.md](docs/breed-model.md); the scripts to rebuild it are in `Tools/BreedModel`.
- iPhone Duo: layouts follow the measured sizes and platform notes in [docs/research-iphone-duo.md](docs/research-iphone-duo.md). Unfolded, screens use two pages aligned to the fold; folded, they fit the outer screen beside the system strip, in every orientation.

## Research

- [Mainland China owners](docs/research-mainland-china.md)
- [Owners in other major markets](docs/research-international.md)
- [Competing apps](docs/research-competing-apps.md)
- [Veterinary and breed reference data, with licensing](docs/research-reference-data.md)
- [Synthesis, including the app name and its rationale](docs/synthesis.md)

## Health information

Miago is not a veterinary service. Nothing in the app or this repository replaces an examination by a veterinarian.
