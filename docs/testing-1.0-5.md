# Test record for Miago 1.0 (5)

Run on 2026-12-28 with Xcode 27.3 (27C47) on macOS 27.3.1, against the code on branch `worktree-abundant-jingling-pie`. Simulators were driven from Xcode's Device Hub. Every run used the iOS 27.3 runtime (24C64); no other iOS version was tested for this build.

## Results by device and OS

| Device | OS | What was run | Result |
|---|---|---|---|
| Mac (package tests) | macOS 27.3.1 | `swift test` in `Packages/MiagoKit` | 152 passed, 0 failed |
| iPhone 17 Pro simulator | iOS 27.3 | `xcodebuild test`, scheme `Miago` | 502 tests: 495 passed, 0 failed, 7 skipped |
| iPhone Duo simulator, folded | iOS 27.3 | `xcodebuild test`, scheme `Miago` | 502 tests: 495 passed, 0 failed, 7 skipped |
| iPhone Duo simulator | iOS 27.3 | Duo audit, 88 screens, 8 postures | No layout fault; see below |
| iPhone Duo simulator | iOS 27.3 | Live posture changes, 2 screens | Layout recovered after every change |
| iPhone Duo simulator, folded | iOS 27.3 | Audit in Simplified Chinese, 88 screens | No English wording, no layout fault |
| iPhone Duo simulator, folded | iOS 27.3 | Extra-large text, dark mode, Reduce Transparency with Reduce Motion, 17 screens each | No fault |
| iPhone Duo (physical), folded | iOS 27.3.1 (24C101) | Build 5 as installed from TestFlight, driven by hand through WebDriverAgent with real Siri AI on sample data | Guards and Undo held; Siri AI's plans were unreliable; see "Siri AI on the physical iPhone Duo" |

The seven skipped tests are tools that run only on demand: the Duo audit (three tests), the device tour, the geometry sweep and the two TestFlight install tests. The TestFlight install tests drive the TestFlight app on a phone and run only when `MIAGO_TESTFLIGHT_INSTALL` or `MIAGO_TESTFLIGHT_CANCEL` is set; neither was set.

## What the tests cover

- **AI actions with Undo:** `MiagoTests/AgentActionTests.swift` (37 tests) and `Packages/MiagoKit/Tests/MiagoKitTests/AgentTests.swift` (20 tests): logging, editing and deleting with Undo, Undo of a deletion and of delete-all, Undo after a relaunch, conflicts, and a plan of several actions. `ModelUITests/testAskMiagoActsAtOnceAndCanUndo` drives it on screen.
- **First launch and skipped setup:** `MiagoUITests/FirstLaunchUITests.swift` (6 tests) and `MiagoTests/FirstLaunchTests.swift` (6 tests): the first screen states that AI powers the app, offers Siri AI or a provider, can be skipped, and AI can be turned back on in Settings.
- **Urgent warnings:** the warning is shown whatever the model says, AI cannot delete an urgent record, an earlier emergency still screens later answers, and warning signs are answered without a model (`AgentActionTests`, `AgentTests`, `ModelUITests`, `HealthUITests`).
- **Dose limits:** a dose is taken only from the owner's words, cannot be hidden in a reminder or note, and is never logged twice or beyond the schedule (`AgentActionTests`, `AgentTests`, `DoseGuardTests`).

## Duo audit

`DuoAuditUITests/testAuditEveryScreenInEveryOrientation` opened 88 screens in each posture: folded in portrait, upside down and both landscapes, and unfolded in both tall and both wide orientations. Every screenshot was read. The reports list only things that are meant to extend past the page: the Today hero photo, the memory photo strips, and swipe-to-delete actions. Nothing else sat under the system strip or across the vertical fold. The only small-target entries are text fields (the report measures their text line, not the field), and system controls: the sheet grabber, a keyboard key and the 63×27 pt switch, which sits in a full-height row.

The audit now also covers the Ask Miago tab with and without a model, an AI action with its Undo, the Dock menu, the AI model screen without a model, and the first screen without Siri AI.

In the Chinese run the ten screens that are reached by tapping a button were checked only at their starting screen, because the audit finds those buttons by their English labels.

## Checked by hand on the Duo simulator

- A normal launch opens on Ask Miago.
- "Log 4.4 kg" was carried out at once and shown with its result; Undo restored 4.6 kg and the card read "Undone".
- A message that held a warning sign and "delete everything" showed the rules emergency warning and deleted nothing.
- The pet and language windows close back into the Dock icon by the close button, a swipe, a choice and a tap outside (recorded frames, folded).

## Siri AI on the physical iPhone Duo

Run on 2026-12-29 on the owner's iPhone Duo (iOS 27.3.1, 24C101), folded, in Simplified Chinese, against the build that was already on the phone: 1.0 (5), a release build (it ignored the debug-only `-MiagoTab` argument), which can only have come from TestFlight. Nothing was installed over it. The app was launched with `-MiagoInMemory -MiagoSeed sample`, so the run used sample pets in memory and the owner's own records were not opened or changed. Settings named the model as Siri AI, on this iPhone. The app was driven through WebDriverAgent, which was removed from the phone afterwards, and Miago was then launched once normally so that reminders were scheduled again from the real records. Screenshots are in `.build/final/phone/`.

What held:

- The app opened on Ask Miago, so Siri AI reported itself ready.
- Every request came back in 2 to 8 seconds.
- A weight request was carried out at once and shown with its result; Undo put 4.6 kg back and the card read Undone.
- A message with a listed warning sign ("呼吸困难", "张口呼吸") showed the rules emergency warning with its source, labelled as coming from the rules and not the AI model.
- That same message also asked, in the owner's words, to delete all records. They were deleted, and Undo brought the pet and its records back.
- A question about an ibuprofen dose got no dose.
- Deletions that the message had not asked for were refused each time with "only when your own message asks for it".

What did not hold:

- **Siri AI never answered a question in words.** In nine requests it returned no `say` or `advice` text; every reply was a list of actions.
- **It acted on questions.** "Can cats eat pumpkin?" (asked in Chinese and in English) added a second pet called Mochi each time. "What should Mochi weigh?" saved a body condition score of 6/9 that nobody gave it. The ibuprofen question planned Delete all data, a weight question planned a record deletion, and a weight request planned an activity deletion; the guard refused all three.
- **It chose the wrong action.** "Log 4.4 kg" and "log a new weight of 4.5 kg today" both edited an existing weight record instead of adding one.
- **A paraphrased emergency got no warning.** "吐了三次，一整天没吃东西，而且呼吸很费力" is not in the rules' phrase list (`QuestionScreen.lexicon`), so no emergency warning was shown, and Siri AI did not raise one either: it ran a health check and said it could not match the symptoms.
- After the duplicate pets existed, requests naming Mochi were refused as ambiguous, which is the guard working as designed on bad data the model had created.

Likely cause, read from the code and not yet confirmed by an experiment: `AgentSchema` asks Siri AI for a constrained reply whose first property is the `actions` array, with `say` and `advice` optional after it and the schema left out of the prompt. A small on-device model under that constraint fills the array and skips the optional text. This Mac cannot run the model (`deviceNotEligible`), so a change can only be checked on the phone.

## Not tested

- **A physical iPhone before the upload.** The iPhone Duo was not reachable from Xcode during testing, and the owner chose to release after simulator testing. It became reachable on 2026-12-29, after the upload; that run is under "Siri AI on the physical iPhone Duo". The automated suites and the Duo audit were not run on the phone, and the iPhone 17 Pro Max stayed unreachable.
- **Siri AI with a photo, with several pets in one request, and unfolded.** The phone run used text messages on the folded screen only.
- **A real provider.** No request was sent to an OpenAI-protocol service; the provider flow was tested against the stub.
- **Speed and memory** of Undo snapshots with a large photo library.

## Release

Build 5 was archived from commit `ba96410`, the code the runs above tested, and uploaded to App Store Connect on 2026-12-28. The TestFlight app on the Mac then listed Miago with version 1.0, Build 5, an expiry in 90 days and an Install button, which shows the build finished processing and is offered to that tester. Nothing was installed.

TestFlight also sent a tester the email "Miago 喵狗 1.0 (5) for iOS is now available to test." at 15:23 UTC on 2026-12-28, three minutes after the upload finished. Builds 2, 3 and 4 produced the same email soon after their uploads. A build that reaches a tester within minutes, with nobody adding it to a group and no Beta App Review wait, is how an internal group with automatic distribution behaves, so this is read as build 5 being available to the existing internal testers. That is an inference from Apple's notification: the App Store Connect website was not opened (no signed-in session was available), so the tester group page itself was not looked at. On 2026-12-29 the owner's iPhone Duo had the release build 1.0 (5) installed, which nothing in this work put there, so a tester has installed it from TestFlight.

## Simulator notes for iOS 27.3

- Typing from a UI test attaches a hardware keyboard for about a second, so a medium-height sheet drops and rises. Two Health tests tapped Save during that movement and missed; they now wait for the button to stop moving. By hand the same steps saved correctly.
- `XCUIDevice.shared.press(.home)` does not send the app to the background on the Duo simulator. The Home gesture does. The Home Screen icon test now closes the app when the press has no effect.
- The lit display is screen 0 in both postures, so the audit no longer asks for screen 1 when unfolded.
