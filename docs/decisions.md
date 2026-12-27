# Product and technical decisions

Decided by the project owner on 2026-12-27, after reviewing the research in this folder and the design prototype. Each decision lists the reason and what it means for the build.

## 1. Minimum iOS version: iOS 26

The prototype uses the current system tab bar and controls. Targeting iOS 26 lets the built screens match it without custom back-ports.

- Main testing runs on the newest installed iOS 27 simulator runtime.
- An iOS 26 simulator runtime is added for a compatibility pass.

## 2. Languages: English and Simplified Chinese

These are the two target markets. Both ship in the first release, and every user-facing string goes through the string catalogue from the start.

## 3. AI: on-device only

No cloud model, no backend, no API keys and no running cost.

- **Breed identification.** Apple Vision finds and crops the animal. A bundled Core ML classifier, trained on openly licensed images, suggests breeds. The first release is expected to cover roughly 40–60 breeds. Accuracy is measured on held-out images before the wording of the confidence levels is fixed.
- **Health check and reminders.** An explainable rules engine built from cited guidelines, not a generative model. Every result can show the data, the rule and the reference that produced it.
- **Why not cloud.** A cloud model needs a backend to hold the key, costs money per use, needs explicit consent under App Store guideline 5.1.2(i), and the large US providers do not serve mainland China.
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
