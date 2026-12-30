# Product and technical decisions

Decided by the project owner on 2026-12-27, after reviewing the research in this folder and the design prototype. Each decision lists the reason and what it means for the build.

## 1. Minimum iOS version: iOS 26

The prototype uses the current system tab bar and controls. Targeting iOS 26 lets the built screens match it without custom back-ports.

- Main testing runs on the newest installed iOS 27 simulator runtime.
- An iOS 26 simulator runtime is added for a compatibility pass.

## 2. Languages: English and Simplified Chinese

These are the two target markets. Both ship in the first release, and every user-facing string goes through the string catalogue from the start.

## 3. AI: the app is operated by AI, Siri AI by default, with optional user-defined providers

Changed by the project owner on 2026-12-28. The first decision (2026-12-27) was on-device only with no generative model. A second one added a model for wording and answers, with the rules engine deciding every health result. The current decision replaces that rule: AI makes health judgments and gives advice, and AI can operate the app.

- **Default model: Siri AI.** Apple's system language model, reached through the Foundation Models framework. Miago ships no key and runs no backend for it.
- **User-defined providers.** The owner can add an API provider that speaks the OpenAI API protocol (base address, model name, key). The key is typed in on the phone and kept in the Keychain. It is never in source code, commit history or the app bundle.
- **AI operates the app.** In Ask Miago the owner says what to do and Miago does it at once: pets, health records, treatments and doses, snacks, reminders, memories, settings, export and import, delete-all and opening any screen. Each action is shown with its result and an Undo, including edits and deletions. Undo reverts only what that action changed. Sharing the vet summary or keepsake book opens the share sheet. The conversation and its Undo are kept on the device (the last 20 requests and any older one with a deletion still to undo, excluded from backup) and are erased by the manual Delete all data. Manual screens stay.
- **What AI leaves to the owner.** Choosing a file, taking a photo, typing a provider key and agreeing to share data happen on their screens; AI only opens them. AI never handles keys and never grants consent. A photo the owner attaches to a message can be used for the pet's photo, a memory, a document or breed identification.
- **Health judgments and advice.** AI gives its own view and advice on health check results, symptom checks and in conversation, always labelled as AI-generated, beneath the rules-based findings.
- **What stays outside AI control,** enforced in code (`MiagoKit`), not in prompts, because errors there can harm a pet:
  - The warning-sign screen and triage rules run on every request. Their urgent and same-day warnings are always shown. AI cannot suppress, downgrade, dismiss or delete them: it may not delete a symptom record with such a warning or turn off its follow-up, and it does not delete a pet or all data while such a record exists (the owner can, in Settings). Sentences in AI advice and answers that play down a vet visit are removed while a warning stands, including a warning from the last three days.
  - Destructive changes. Deleting, stopping a medicine, turning medical notifications off, turning iCloud sync on and marking a pet as passed away happen only when the owner's own message asks for it, so text stored in a record cannot trigger them. Deletes need the exact name or entry. Undo is all or nothing, and an action whose Undo cannot be saved is not carried out.
  - Medicine dose limits. AI may only record a medicine name, amount, unit, frequency and time exactly as the owner stated them, may not log a dose that is not due or log one twice, and AI wording about medicines or doses is removed.
- **Data sent to a user-defined provider.** What the owner types, the parts of the pets' records a request needs (profiles, logs, medicines and doses, reminders, notes, settings) and, for a breed second opinion, the pet's photo. A photo attached in Ask Miago is used on the device and is not sent. The owner agrees once on a screen that names the provider's address, as App Store guideline 5.1.2(i) requires; because what is sent changed, earlier agreement is asked for again. Siri AI requests stay on Apple's system.
- **No model available,** or AI not set up in Miago. Manual screens and everything rules-based keep working, including warning signs in Ask Miago. AI features point to Settings.
- **Routing.** A request is first routed to an area of the app and only that area's records and actions are sent for planning. Siri AI then plans with guided generation, which also keeps it within its small on-device context.
- **Breed identification.** Apple Vision finds and crops the animal. A bundled Core ML classifier, trained on openly licensed images, suggests breeds on the device. The model's second opinion is shown beside it, not instead of it.
- **Health check and reminders.** An explainable rules engine built from cited guidelines. Every rules result can show the data, the rule and the reference that produced it.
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

## 6. Pet diary: part of the existing story, not a second place to write

Decided for 1.1 on 2026-12-29.

- **What was there.** `Memory` is the story: photos, captions, milestones and private notes, shown in `MemoriesScreen` and the keepsake book. `DayEntry` rates good and hard days in comfort care. The Quick log note belongs to the health log and can also be copied to the story.
- **Decision.** A diary page is a `Memory`. The old "New memory" sheet became the diary page, so there is one place to write. `Memory` gained a mood and the id of the question that was asked. `DayEntry` stays as it is, because it feeds the comfort-care pattern.
- **The question** changes every day and follows what was logged lately (a walk, a vet visit, a treat, the first days at home, a birthday). Comfort care and remembrance have their own quiet questions. The owner writes the page; Miago only offers the first words.
- **Dictation** uses Apple's Speech framework in Simplified Chinese or English. It runs on the device when the language is supported there and otherwise uses Apple's speech service, which the permission text says. Sound goes from the microphone to the recogniser in memory and is never written to a file.
- **Mood** is read by word lists in `MiagoKit`, in both languages, not by a language model. It works without AI and only decides how the 3D pet reacts.

## 7. 3D pet: a shared body shaped and painted by the photo, on the device

Decided for 1.1 on 2026-12-29. The code is `Packages/PetStudio`.

### Routes compared

Licences were read in the projects' own licence files and model cards on 2026-12-29. Sizes are the published weight files. UNVERIFIED: the likeness and device columns for the routes that were not built are a judgement from general knowledge of those projects, not from running them.

| Route | Likeness | Can be animated | On an iPhone | Licence | Result |
|---|---|---|---|---|---|
| TripoSR (one image to mesh) | Good from the front, soft at the back | No skeleton; a still object | 1.68 GB of weights | MIT, code and weights | No: still object, app size |
| TRELLIS / TRELLIS.2 | Best of the generators | No skeleton | 3.3 GB / 16.2 GB; the second asks for a 24 GB NVIDIA GPU | MIT; the renderer it uses has its own licence | No: cannot run on a phone |
| Hunyuan3D 2.1 | Very good | No skeleton | Desktop GPU | Not valid in the EU, UK and South Korea; limits by monthly users | No: licence, size |
| Stable Fast 3D | Good | No skeleton | Desktop GPU | Free below USD 1M yearly revenue, with registration | No: licence condition, still object |
| Apple SHARP | Good near the camera angle only | No | Possible | Weights for research only | No: licence |
| SMAL animal models | Body shape, little coat | Yes | Yes | Non-commercial; training for commercial use is also excluded | No: licence |
| 3D-Fauna | Rough shape and texture | Yes | Not published for phones | Code MIT; terms of the weights not confirmed | No: likeness |
| Automatic rigging of a generated mesh (UniRig) | Depends on the mesh | Yes | 8 GB CUDA GPU | MIT code | No: cannot run on a phone |
| Object Capture (Apple) | Best, from many photos | No | Yes, on iPhones with LiDAR | Apple SDK | No: needs a still pet and dozens of photos |
| **Shared skeleton and sculpted body, fitted and painted from the photo** | Face, coat, markings and eye colour come from the photo; the body is an approximation | Yes, by design | Yes; no weights to ship | Own code and Apple frameworks | **Chosen** |

### What the prototype had to prove

- **Finding the pet.** Apple Vision returns 25 joints and an outline for cats and dogs. A close-up that fills the frame gives no joints; adding a margin around the photo fixes that, so the reader retries with margins.
- **Likeness.** About 250 openly licensed photos of more than a dozen breeds were run through the tool. Pets of one breed with different coats come out clearly different, and a test checks this for two Labradors and two Persians.
- **Speed.** Fitting and painting one photo takes about 0.2 seconds on an M4 Max Mac, plus Vision. Building the body takes about 0.01 seconds, so only the recipe and the coat are stored (about 1 MB) and the body is rebuilt when shown.

### How it works

1. Vision finds the animal, its joints and its outline. Photos with no pet, another species, several pets, a hidden or turned face, a small face, poor or coloured light or blur are refused with the reason.
2. The head pose is solved from the eyes, nose and ears, together with eye spacing, muzzle and ears. Legs, tail and girth follow the joints that are visible. The breed only fills in what the photo cannot show, such as short legs in a head-only photo.
3. The photo's own pixels are projected onto the body. The unseen side is mirrored. The rest grows from the nearest visible coat, with stripes when the forehead shows a tabby.
4. Metal draws fur, eyes, light and shadow. Breathing, blinking, ears, tail, touch and moods are computed, not recorded. The time of day sets the pose and the light.

### Body scan with LiDAR

Added for 1.1 (8) on 2026-12-29, at the owner's request.

- **What it is for.** LiDAR gives distance, not colour. It cannot replace the photo, but it measures what a photo of a face cannot show: how long the back and legs are and how full the body is. The coat, markings, face and eyes still come from the photo.
- **Which iPhones.** Only those with a LiDAR scanner. Apple's specifications list it for iPhone 18 Pro and not for iPhone Duo (read 2026-12-29). Elsewhere the scan is not offered and nothing else changes.
- **How.** ARKit gives a depth image with each camera picture. Vision finds the joints and the outline in the picture, and depth turns them into points in metres. Each picture is measured by itself and the middle value of many is kept, so the pet may walk about. A mesh of the room or Object Capture would need it to stay still. A scan whose pictures disagree is refused.
- **Fitting.** The scan is kept beside the photo's shape in the recipe, so it can be removed or repeated, is in backups and needs no new CloudKit field. The coat is moved with the body, so a white paw stays on the paw.
- **A drawn pet has a larger head than a real one.** Real proportions are compared with an average pet, not with the drawn body. The averages come from nine side-on photos (six dogs, three cats), which is few. The head counts only half when the size is worked out.
- **Privacy.** Pictures and depth are measured in memory and dropped. Only seven numbers and a date are kept.
- **Not verified on a phone.** No LiDAR iPhone was available. Tests use depth images computed from bodies of known shape, with noise and movement; back, legs and girth come back within 15%. UNVERIFIED: how thick fur, black coats and Vision's live joints behave in a real scan.

### Limits accepted

- It is a likeness, not a scan. From a head-only photo most of the body is an estimate.
- Collars, harnesses and hands in front of the pet can leave colour on the coat.
- Hairless and very curly coats are only approximated, and every pet shares one build per species.
- The iOS Simulator cannot run the Vision requests. Tests and simulator runs read results that the same code recorded on a Mac (`Tools/PetFigure/Fixtures`).

## Release note: mainland China

Publishing on the China App Store needs an ICP filing by a mainland entity. The owner will handle this later. It affects release, not the build.

## Left out of the first release

Family sharing, an expense log and widgets. `synthesis.md` lists the pain points that are not addressed and why.
