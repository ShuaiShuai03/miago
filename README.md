# Miago

Miago (喵狗) is a native iOS app that helps owners care for a cat or dog through its whole life: preparing for and welcoming a pet, the puppy or kitten months, adult and senior years, comfort care at the end, and remembrance.

## Status

Version 1.1 is built: a native SwiftUI app for iPhone (iOS 26 or later) in English and Simplified Chinese, with all five capabilities below working on-device and AI that can operate the app (optional: everything manual and rules-based works without it). It is in internal TestFlight testing. It has not been submitted to the App Store.

- Testing: [docs/testing-1.1.md](docs/testing-1.1.md) records what was run for 1.1, on which device and OS, and what was not tested. [docs/testing-1.0-5.md](docs/testing-1.0-5.md) is the record for 1.0 (5).
- Research: [docs/synthesis.md](docs/synthesis.md) ranks what owners struggle with and ties each point to a feature or to the reason it is left out.
- Decisions: [docs/decisions.md](docs/decisions.md) records the minimum iOS version, languages, AI model, storage and reference-data choices.
- Design: a Figma prototype of every first-release screen, with light and dark appearance, larger text sizes, iPhone Duo layouts, and empty, loading, error and permission states.

## What the first release does

1. **Breed suggestion** from a photo, with honest confidence, mixed-breed and unclear-photo outcomes, and easy correction.
2. **Health tracking** over time: weight, body condition, appetite, water, symptoms.
3. **Health check** against cited veterinary reference data, showing the data, the method and the source for every finding. It is guidance, not a diagnosis.
4. **Schedules** for medical treatments (medicines, vaccines, deworming) and, separately, for snacks.
5. **Reminders** for grooming, walks and daily care that say why they appear and can be edited, snoozed or turned off.

New in 1.1:

6. **Diary.** A question for today that follows what was logged, dictation in Chinese and English, and pages from the same time in earlier years.
7. **3D pet.** One photo becomes an animated 3D pet with the same coat, markings and eyes. It breathes, blinks, sleeps at night, responds to touch and reacts to the diary. Everything is made on the iPhone.

On top of these, **AI operates the app**. In "Ask Miago" the owner says what to do and Miago does it at once, showing each action with its result and an Undo. It also answers care questions from the pet's record, gives its own view and advice on health results (labelled as AI-generated), gives a second opinion on breed from the photo and drafts memory captions and vet notes. The model is Siri AI (Apple's system model) by default, or a provider the owner adds that speaks the OpenAI API protocol.

Two things stay outside AI control, in code: the rules-based urgent and same-day vet warnings are always shown and cannot be downgraded or deleted by AI, and AI cannot invent or change a medicine dose or log a dose beyond the schedule. Without a model, the manual screens and everything rules-based keep working. See [docs/decisions.md](docs/decisions.md).

## Build and run

Requirements: Xcode 27.3 or later and [XcodeGen](https://github.com/yonaskolb/XcodeGen).

```sh
xcodegen generate
xcodebuild -project Miago.xcodeproj -scheme Miago -destination 'platform=iOS Simulator,name=iPhone 17 Pro' build
```

Or open `Miago.xcodeproj` in Xcode and run the `Miago` scheme.

- **No API keys to build or run.** Breed suggestions, the health check and reminders run on the device, and Siri AI needs no key. The repository, its history and the app bundle hold no key.
- **Optional provider key.** To use your own provider, open Settings › AI and privacy › Model › Add a provider in the running app and enter its HTTPS address, model name and key. The key is stored in the iPhone's Keychain (this device only, not synced, not exported). Nothing is sent to a provider until you agree on a screen that names its address.
- **Siri AI on the Simulator.** Apple's system model is not available on the Simulator. Launch with `-MiagoModel stub` to see the model features with canned text, or `-MiagoModel off` to see the app without a model. UI tests use the stub.
- **Signing for a device.** Copy `Config/Signing.example.xcconfig` to `Config/Signing.local.xcconfig` and set your team ID and bundle identifier. That file is git-ignored. iCloud sync needs an Apple Developer Program membership; without it the app runs with local storage only.
- **Sample data.** Launch with `-MiagoInMemory -MiagoSeed sample` to get three sample pets in a throwaway store. Other debug launch arguments are listed in `CLAUDE.md`.
- **Breed model on the Simulator.** Vision runs on the CPU in the Simulator and its suggestions there are not representative. Judge breed suggestions on a device.
- **3D pet on the Simulator.** The Simulator cannot analyse the photo. Set `MIAGO_PET_ANALYSIS` to `Tools/PetFigure/Fixtures/analysis` in the app's environment to use recorded results for the sample photos. To add a photo, run `swift run -c release --package-path Packages/PetStudio petstudio analyse <folder> <photo>`.

## Tests

```sh
(cd Packages/MiagoKit && swift test)
(cd Packages/PetStudio && swift test)
xcodebuild -project Miago.xcodeproj -scheme Miago -destination 'platform=iOS Simulator,name=iPhone 17 Pro' test
```

`MiagoKit` holds the rules engines (nutrition, body condition, life stages, vaccine plan, dose schedules, symptom triage, health assessment, reminder scheduling), the model layer (provider validation, OpenAI-protocol coding, prompts, the action catalogue and parser, and the guards for doses and warnings) and their tests. `MiagoTests` covers the app's own logic, including notification planning, data export and import, localisation and the breed decision rules. `MiagoUITests` drives the main flows.

The iPhone Duo is checked separately on the iPhone Duo simulator: `DuoAuditUITests` opens every screen in each posture (folded and unfolded, in portrait, upside down and both landscapes), saves a screenshot and reports anything off-screen, under the system strip or across the fold. The procedure is in [CLAUDE.md](CLAUDE.md).

## How it is built

- `Packages/MiagoKit`: pure Swift rules engines. Every health value is listed with its source and verification status in [Packages/MiagoKit/README.md](Packages/MiagoKit/README.md); the values were re-read at their primary sources in [docs/research-verified-values.md](docs/research-verified-values.md).
- `Miago`: the SwiftUI app, SwiftData storage with optional private iCloud sync, local notifications, and the Vision plus Core ML breed identifier.
- `Packages/PetStudio`: the 3D pet, from photo analysis to Metal drawing. How it was chosen and what it cannot do is in [docs/decisions.md](docs/decisions.md), section 7. It uses no third-party model, asset or code.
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
