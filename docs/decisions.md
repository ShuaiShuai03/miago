# Product and technical decisions

Decided by the project owner on 2026-12-27, after reviewing the research in this folder and the design prototype. Each decision lists the reason and what it means for the build.

## 1. Minimum iOS version: iOS 26

The prototype uses the current system tab bar and controls. Targeting iOS 26 lets the built screens match it without custom back-ports.

- Main testing runs on the newest installed iOS 27 simulator runtime.
- An iOS 26 simulator runtime is added for a compatibility pass.

## 2. Languages: English and Simplified Chinese

These are the two target markets. Both ship in the first release, and every user-facing string goes through the string catalogue from the start.

## 3. AI: Siri AI by default, with optional user-defined providers

Changed by the project owner on 2026-12-28. The first decision (2026-12-27) was on-device only with no generative model; the rules engine and the bundled classifier from that decision stay.

- **Default model: Siri AI.** Apple's system language model, reached through the Foundation Models framework. Miago ships no key and runs no backend for it.
- **User-defined providers.** The owner can add an API provider that speaks the OpenAI API protocol (base address, model name, key). The key is typed in on the phone and kept in the Keychain. It is never in source code, commit history or the app bundle.
- **What the model does.** It explains rules-engine results in plain language, answers care questions ("Ask Miago") from the pet's record and the cited guidelines, gives a second opinion on breed from the photo, and drafts notes (memory captions, vet-visit notes) for the owner to edit.
- **What the model does not do.** It does not produce health results. The rules engine still decides every finding, citation and "see a vet" warning. Model wording is labelled as AI-generated, is never a diagnosis and never suggests medicines or doses.
- **Data sent to a user-defined provider.** Text from the pet's record and, where a feature needs it, the pet's photo. The owner agrees once on a screen that names the provider's address, as App Store guideline 5.1.2(i) requires. Siri AI requests stay on Apple's system.
- **No model available.** Siri AI is missing on older iPhones, when Apple Intelligence is off and in some regions, including mainland China. Everything rules-based keeps working. Model features show a short note, and setup offers once to add a provider.
- **Breed identification.** Apple Vision finds and crops the animal. A bundled Core ML classifier, trained on openly licensed images, suggests breeds on the device. The model's second opinion is shown beside it, not instead of it.
- **Health check and reminders.** An explainable rules engine built from cited guidelines. Every result can show the data, the rule and the reference that produced it.
- **Licensing note.** The best-licensed training set found, Oxford-IIIT Pet, is CC BY-SA 4.0 and leaves photo copyright with the photographers. The trained model is therefore released under CC BY-SA with attribution. This is a working reading of the licence, not legal advice.

## 4. Storage and sync: on-device with iCloud sync

- Records are stored on the device with SwiftData. There is no Miago account.
- Sync uses the owner's private iCloud database through CloudKit. It can be turned off, and the app works fully without it.
- Export and import are free and always available.
- The CloudKit entitlement requires Apple Developer Program membership and a signed build, so sync can only be exercised on a signed build with an iCloud account, not in unit tests.

## 5. Health reference data: published veterinary guidelines, cited

- Guidance is restated in original wording, with a citation on every result. Main sources: AAHA, AAHA/AAFP, WSAVA, ESCCAP, CAPC, TroCCAP, the MSD Veterinary Manual and local rabies law.
- Only openly licensed data is bundled: Wikidata breed names (CC0) and published growth and lifespan studies (CC BY).
- Validated pain and quality-of-life questionnaires are licensed instruments. The app links to them and does not reproduce them.
- Some values in `research-reference-data.md` were read only as search excerpts. Each value is re-read at its primary source before it is coded.

## Release note: mainland China

Publishing on the China App Store needs an ICP filing by a mainland entity. The owner will handle this later. It affects release, not the build.

## Left out of the first release

Family sharing, an expense log and widgets. `synthesis.md` lists the pain points that are not addressed and why.
