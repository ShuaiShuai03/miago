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
| Physical iPhone | none | not run | Siri AI is not verified; see "Not tested" |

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

## Not tested

- **A physical iPhone.** The iPhone Duo was not reachable from Xcode during testing, and the owner chose to release after simulator testing and check on the device from TestFlight.
- **Siri AI.** The Simulator has no Siri AI, so every AI run above used the debug stub model. Real Siri AI, including its plans for actions and its health advice, is unverified.
- **A real provider.** No request was sent to an OpenAI-protocol service; the provider flow was tested against the stub.
- **Speed and memory** of Undo snapshots with a large photo library.

## Release

Build 5 was archived from commit `ba96410`, the code the runs above tested, and uploaded to App Store Connect on 2026-12-28. The TestFlight app on the Mac then listed Miago with version 1.0, Build 5, an expiry in 90 days and an Install button, which shows the build finished processing and is offered to that tester. Nothing was installed.

TestFlight also sent a tester the email "Miago 喵狗 1.0 (5) for iOS is now available to test." at 15:23 UTC on 2026-12-28, three minutes after the upload finished. Builds 2, 3 and 4 produced the same email soon after their uploads. A build that reaches a tester within minutes, with nobody adding it to a group and no Beta App Review wait, is how an internal group with automatic distribution behaves, so this is read as build 5 being available to the existing internal testers. That is an inference from Apple's notification: the App Store Connect website was not opened (no signed-in session was available), so the tester group page itself was not looked at.

## Simulator notes for iOS 27.3

- Typing from a UI test attaches a hardware keyboard for about a second, so a medium-height sheet drops and rises. Two Health tests tapped Save during that movement and missed; they now wait for the button to stop moving. By hand the same steps saved correctly.
- `XCUIDevice.shared.press(.home)` does not send the app to the background on the Duo simulator. The Home gesture does. The Home Screen icon test now closes the app when the press has no effect.
- The lit display is screen 0 in both postures, so the audit no longer asks for screen 1 when unfolded.
