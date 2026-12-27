# 06 — iPhone Duo platform brief for Miago

> **Measured later on a physical iPhone Duo (iOS 27.3.1)** by running Miago with a geometry readout while the device was folded, unfolded and rotated by hand. Window size, then the content area inside the safe area:
>
> | Posture | Window (pt) | Content (pt) | Insets | Size classes | Tab bar |
> |---|---|---|---|---|---|
> | Folded, portrait | 466×678 | 382×644 | trailing 84, bottom 34 | compact / regular | vertical, in the trailing strip |
> | Folded, landscape | 678×466 | 594×432 | leading or trailing 84, bottom 34 | compact / compact | vertical, in the strip |
> | Unfolded, tall | 669×951 | 669×835 | top 82, bottom 34 | regular / regular | horizontal, bottom |
> | Unfolded, wide | 951×669 | 867×635 | trailing 84, bottom 34 | regular / regular | vertical, in the trailing strip |
>
> These replace the "unverified" inner-display and landscape sizes below. The half-open postures were not measured.

Written 2026-12-27 on this Mac (Xcode 27.3 / build 27C47, iOS 27.3 simulator SDK, iOS 27.1 simulator runtime 24A94425).

## How to read this brief

Every statement carries a source tag. Apple's wording is paraphrased throughout; follow the URL for the exact text.

| Tag | Meaning |
|---|---|
| **[H]** | Read by me in the local SDK: UIKit/AVFoundation/AVKit/XCUIAutomation headers, or SwiftUI/SwiftUICore `.swiftinterface` plus the doc comments extracted from the SDK's symbol graph |
| **[D]** | Apple documentation, HIG, Tech Talk transcript, release notes or App Store Connect help. I checked the downloaded copy for the statement; URL given |
| **[F]** | Apple staff post on Apple Developer Forums. Retrieved through a search-extract tool, not fetched directly (the forum blocks direct fetches), so slightly less certain than [D] |
| **[S]** | Measured by me on the "Miago iPhone Duo" simulator (iOS 27.1 runtime) with the probe app |
| **[P]** | Observed by the lead on the physical iPhone Duo (iOS 27.3.1) and relayed to me; I did not touch the device |
| **[3P]** | Third-party article; not Apple, not reproduced by me |
| **[I]** | My inference from the above; not observed |

What was and was not verified empirically: I reached exactly **one** state in the simulator — hinge closed, portrait, outer display, a bare SwiftUI view. I did **not** observe the inner display, landscape, partially open poses, or how `TabView`, `NavigationSplitView`, `NavigationStack`, `.sheet` or `ArrangementView` render. The reasons are in sections 4 and 7. Everything about those states below is [D], [F], [P], [3P] or [I].

URL shorthand used below:

- **HIG** https://developer.apple.com/design/human-interface-guidelines/designing-for-iphone-duo
- **PREP** https://developer.apple.com/documentation/technologyoverviews/preparing-your-app-for-iphone-duo
- **BARS** https://developer.apple.com/documentation/technologyoverviews/adjusting-bar-behavior-on-iphone-duo
- **STEPS** https://developer.apple.com/iphone-duo/prepare/
- **RR** https://developer.apple.com/documentation/swiftui/reservedregion
- **TT1–TT6** Tech Talks https://developer.apple.com/videos/play/tech-talks/111461/ (Prepare your app), `…/111462/` (Raise the bar), `…/111463/` (Adaptive layouts), `…/111464/` (Multiple displays and scenes), `…/111465/` (Camera), `…/111466/` (Design)
- **LAB** https://developer.apple.com/forums/thread/847644 (DTS summary of the iPhone Duo Group Labs)
- **HUB** https://developer.apple.com/documentation/xcode/interacting-with-your-app-in-device-hub

---

## 1. Device facts (verified)

| Fact | Value | Source |
|---|---|---|
| Model identifier / name / model number | `iPhone19,4` / iPhone Duo / A3447 | [H] `iPhone Duo.simdevicetype/Contents/Resources/{profile,capabilities}.plist` |
| Simulator device type, minimum runtime | `com.apple.CoreSimulator.SimDeviceType.iPhone-Duo` (alias `…V68`), `minRuntimeVersion` 27.1 | [H] profile.plist |
| Idiom | `phone` (`UIDevice` and the trait collection both report phone) | [H], [S] |
| Outer ("cover") display | screen ID 1, 1398 × 2034 px @3x = **466 × 678 pt**, native rotation 0, P3, 460 ppi. Corner radii UL 8, LL 8, UR 59, LR 59; the small radii are the hinge side | [H]; size confirmed [S] and [P] |
| Inner display | screen ID 3, 2007 × 2853 px @3x = **669 × 951 pt** as a panel, `nativeRotation` 270, corner radius 55 on all corners, 460 ppi | [H] |
| Inner display relative to the closed device | With the device in portrait, `devicectl` reports the inner display at `currentOrientation: rot90`. So unfolding a device held in portrait gives the **wide** layout, 951 × 669 pt; 669 × 951 pt appears after rotating the open device 90° | [S] + [I]; 951 × 669 also measured by [3P] https://randyventures.com/blog/iphone-duo-screen-sizes-and-layout-notes-for-developers |
| Simulated physical size | outer 3.04 × 4.42 in (≈ 5.4 in diagonal), inner 4.36 × 6.20 in (≈ 7.6 in diagonal) | [S] `devicectl device info displays` |
| Other displays in the profile | "Resizable" scene display (up to 7680 × 4320), TV-out, CarPlay | [H] |
| Biometrics | `touch-id` true, `pearl-id` false in the simulator capabilities (Touch ID, not Face ID) | [H]; not confirmed on hardware |
| Dynamic Island | supported; on the outer display it is a vertical pill at the top of the trailing strip | [H], [P] |
| iPad-style windowing | `DeviceSupportsEnhancedMultitasking` false | [H] |
| Cameras | New device types `builtInOuterUltraWideCamera`, `builtInInnerUltraWideCamera` (iOS 27.1). Each display has a front camera; the inner one is hidden until active | [H] `AVCaptureDevice.h`; [D] PREP |
| Hinge range | 0° (closed) to 180° (flat). Statuses: `closed`, `partiallyOpen`, `fullyOpen` | Range: [H] `SpringBoardFoundation.framework/hinge-samples.csv` in the runtime (an internal sample file, not documentation). Statuses: [H] |
| Angle thresholds | Apple publishes none. The simulator's SpringBoard logged `Swap boundary 0.0° -> 85.0°` at boot. A third party measured in Device Hub: Partially Open ≈ 128°, inner display takes over at ≈ 140° when opening, outer at 75–80° when closing | [S] log; [3P] https://individuation.dev/guides/test-apps-on-the-iphone-duo-simulator. Do not code against these |
| Scenes and screens while closed | 1 connected `UIWindowScene`, `UIScreen.screens.count` 1, screen bounds 466 × 678, scale 3 | [S] |

---

## 2. APIs (signatures and what the SDK documentation says)

Everything here is iOS 27.1 unless noted; gate with `if #available(iOS 27.1, *)`. I compiled every SwiftUI API in this section against the 27.3 SDK with deployment target iOS 26.0 and Swift 6 (`** BUILD SUCCEEDED **`).

### 2.1 Arrangement — a two-pane container that follows the fold [H]

```swift
struct ArrangementView<Primary: View, Secondary: View>: View {
    init(@ContentBuilder primary: () -> Primary, @ContentBuilder secondary: () -> Secondary)
    init(_ configuration: ArrangementViewStyleConfiguration)
}
func arrangementViewStyle(_ style: some ArrangementViewStyle) -> some View
protocol ArrangementViewStyle
static var automatic: AutomaticArrangementViewStyle
static var split: SplitArrangementViewStyle
static var overlay: OverlayArrangementViewStyle
func axes(_ axes: Axis.Set) -> SplitArrangementViewStyle
func axes(_ axes: Axis.Set) -> OverlayArrangementViewStyle
func splitArrangementLayoutRatio(_ ratio: CGFloat?) -> some View
func splitArrangementLayoutRatio(minHorizontal:idealHorizontal:maxHorizontal:minVertical:idealVertical:maxVertical:) -> some View
func splitArrangementLayoutSize(minWidth:idealWidth:maxWidth:minHeight:idealHeight:maxHeight:) -> some View
func splitArrangementFixedLayoutSize(horizontal: Bool = true, vertical: Bool = true) -> some View
func overlayArrangementEdge(_ edge: VerticalEdge?) -> some View
func overlayArrangementEdge(_ edge: HorizontalEdge?) -> some View
@Environment(\.splitArrangementAxis) var axis: Axis?
@Environment(\.overlayArrangementZIndex) var zIndex: Int
```

- The view lays out its two children from the available size, the size class and hardware features. The automatic style resolves to split. [H]
- Split: side by side when the container is wider than tall, primary above secondary when taller than wide, each kept on its own side of the fold. [D] PREP
- `.split.axes(.horizontal)` in a container that is taller than wide shows **only the primary view**. [D] https://developer.apple.com/documentation/swiftui/splitarrangementviewstyle, TT3
- Overlay: primary layered over secondary; when the device is partially open the primary moves to the trailing or bottom side of the fold and the secondary to the leading or top side. [D] PREP
- `splitArrangementAxis` is `nil` outside a split arrangement. `overlayArrangementZIndex` changes as the device folds. [H], [D] TT3
- Ratio and size modifiers are preferences; the highest `layoutPriority` view is sized first. [H]
- Placement rules: navigation containers go around it, not inside it; do not put it inside `List`, `ScrollView` or `NavigationSplitView`. [D] HIG, PREP, TT3
- A `safeAreaBar` attached to one pane stays with that pane; a DTS engineer confirmed this pattern for keeping a bottom bar on one side of the fold. [F] https://developer.apple.com/forums/thread/847790
- UIKit: `UIArrangementViewController` with `setViewController(_:for: .primary/.secondary)`, `updateArrangement(.split.axes(.horizontal))`, `state(for:)` (`zIndex`, `splitAxis`, `isHidden`); `UISplitArrangement.Dimension` (`.automatic`, `.intrinsic`, `.fractional(_:)`, `.absolute(_:)`); `UIOverlayArrangement.ViewProperties.edge`. [H] `UIArrangementViewController.h`, `UISplitArrangement.h`, `UIOverlayArrangement.h`

### 2.2 Reserved regions — the fold and the cameras [H]

```swift
struct ReservedRegion: Equatable, Hashable, Identifiable, Sendable {
    var id: ReservedRegion.ID { get }
    var kind: ReservedRegion.Kind { get }
    var frame: CGRect { get }
    var margins: EdgeInsets { get }
    var isActive: Bool { get }
}
extension GeometryProxy {
    func reservedRegions(kind: ReservedRegion.Kind,
                         options: ReservedRegion.QueryOptions = [],
                         layoutDirectionBehavior: LayoutDirectionBehavior = .mirrors) -> [ReservedRegion]
}
```

- Kinds: `.occlusion` (something covers the content: Dynamic Island, a camera, window controls) and `.division` (content should split in two: the fold). [H]
- The call returns the **active** regions that intersect the view; add `.includeInactive` for the rest. [H]
- `frame` is in the view's own coordinate space and already contains the region's margins, so do not add them again. [D] RR
- With the device flat the fold region is inactive and zero points wide. [D] TT3
- The inner camera's region is active only while that camera is in use; the outer camera's is always active. [D] RR
- Lists, scroll views, tables and collection views are **not** split around a division for you. [D] RR
- Frames are mirrored for right-to-left by default; pass `.fixed` to opt out. [H]
- UIKit: `UIView.reservedRegions(kind:options:)`; when called from `layoutSubviews()`, layout re-runs as regions change. [H] `UIView.h`, `UIViewReservedRegion.h`
- `CustomStringConvertible` on these types arrives in iOS 27.2. [H]

### 2.3 Hinge — input only, never layout [H]

```swift
struct DeviceHinge: Hashable, Sendable { var status: DeviceHinge.Status; var angle: Angle }
struct DeviceHingeContext: Equatable, Sendable { var hinge: DeviceHinge? }
func onHingeChange(isEnabled: Bool = true,
                   _ action: @escaping (_ oldContext: DeviceHingeContext, _ newContext: DeviceHingeContext) -> Void) -> some View
```

- It is read through a **view modifier**, not an environment value. The action fires with the initial context and on every change. [H]
- The SDK documentation says plainly not to use hinge updates for layout and to use `ArrangementView` or `ReservedRegion` instead; hinge updates are for treating the hinge as an input (animation, games, showing the angle). Same note in `UIHinge.h` for `UIHingeInteraction`. [H]
- `context.hinge` is `nil` where no hinge is available. [H]
- There is no pose value to read and no API that says "this is an iPhone Duo". [F] LAB, https://developer.apple.com/forums/thread/847775
- Measured: closed device reports status `closed`, angle 0.0°. [S]

### 2.4 Vertical bar — the trailing strip [H]

```swift
func toolbarVerticalBehavior(_ behavior: ToolbarVerticalBehavior) -> some View
func toolbarVerticalCompressionBehavior(_ behavior: ToolbarVerticalCompressionBehavior) -> some View
extension ToolbarContent { func axisBehavior(_ behavior: ToolbarItemAxisBehavior) -> some ToolbarContent }
@Environment(\.toolbarVerticalEdge) var toolbarVerticalEdge: HorizontalEdge?
```

| Type | Values | What the SDK documentation says [H] |
|---|---|---|
| `ToolbarVerticalBehavior` | `.automatic`, `.disabled` | Disabled returns bar content to the normal top and bottom bars and turns the status bar horizontal again. Meant for full-screen players and non-scrolling layouts such as a calculator. Choose once per screen; do not toggle with view state. Resolution: `NavigationStack` uses its top view, `TabView` its selected tab, `NavigationSplitView` its trailing-most column; sheets resolve their own |
| `ToolbarVerticalCompressionBehavior` | `.automatic` (keeps the tab bar on iOS), `.prefersToolbarItems`, `.prefersTabBar` | Which of the tab bar and the toolbar items gives way first when the strip is too short |
| `ToolbarItemAxisBehavior` | `.automatic`, `.horizontalOnly`, `.verticalPreferred` | Automatic: image items can go on either axis; text items and custom views are horizontal only. A horizontal-only item is hidden when no horizontal bar exists |
| `toolbarVerticalEdge` | `.leading`, `.trailing`, `nil` | Read-only. The edge the system would use for the strip in this context, whether or not one is showing; `nil` where a strip is never used |

- UIKit: `UIViewController.preferredVerticalBarBehavior`, `childForPreferredVerticalBarBehavior`, `setNeedsUpdateOfVerticalBarConfiguration()`, `UINavigationItem.verticalBarCompressionBehavior`, `UIBarButtonItem.axisBehavior`, `UITraitCollection.verticalBarEdge`, `UIView.LayoutRegion.bar(onEdge:extent:)` (27.1), `bar(onEdge:)` (27.2). [H]
- Related, iOS 27.0: `visibilityPriority` on toolbar items, `ToolbarOverflowMenu`, `sceneAccessory`. [H], [D] BARS
- Related, iOS 26.0: `safeAreaBar(edge:alignment:spacing:content:)` for `VerticalEdge` and `HorizontalEdge`. [H]

### 2.5 Margins [H]

```swift
struct ContentMarginGuide { static var container: ContentMarginGuide { get } }
func contentMargins(for guide: ContentMarginGuide, edges: Edge.Set = .all, alignment: Alignment? = nil) -> some View
extension GeometryProxy { func contentMargins(for guide: ContentMarginGuide, edges: Edge.Set = .all) -> EdgeInsets }
```

- `.container` vends the system layout margins (16–20 pt on iPhone). The SDK documentation names iPhone Duo: next to a vertical bar the two sides can differ, and it asks you to apply or read the guide rather than hard-code numbers. [H]
- Measured on the closed outer display: leading 20, trailing 0, top 0, bottom 0. [S]

### 2.6 Camera [H]

```swift
struct CameraCaptureAccessory<Content: View>: SceneAccessoryContent {
    init(@ContentBuilder content: @escaping () -> Content)
    init(isEnabled: Binding<Bool>, @ContentBuilder content: @escaping () -> Content)
}
func sceneAccessory<C: SceneAccessoryContent>(@ContentBuilder content: () -> C) -> some View
func onAvailabilityChange(perform action: @escaping (Bool) -> Void) -> some SceneAccessoryContent
```

- The accessory may be shown while the app is in the foreground with a running capture session; the system decides whether and where. Its content can be interactive. `sceneAccessory` itself is iOS 27.0. [H]
- UIKit: `UISceneAccessory.cameraCapture(sceneConfiguration:)`; session role `UIWindowSceneSessionRoleCameraCaptureAccessory`. [H]
- AVFoundation: `AVCaptureDevice.DeviceType.builtInOuterUltraWideCamera` / `.builtInInnerUltraWideCamera`, found only through `AVCaptureDevice.DiscoverySession`. [H]
- AVKit: `AVCaptureDeviceDirectionCoordinator(view:deviceTypes:changeHandler:)`; `deviceDirections.forwardFacingDeviceDescriptors` / `.backwardFacingDeviceDescriptors`; `AVCaptureDeviceDescriptor` (`deviceType`, `position`, `uniqueID`, `localizedName`). Create it on the main thread; the map is empty until the first callback. [H] `AVCaptureDeviceDirectionCoordinator.h`
- PhotosUI and `_PhotosUI_SwiftUI` contain no 27.1 additions. [H]

### 2.7 UI testing [H]

```swift
XCUIDevice.shared.hinge?.angle = .pi
```

- `XCUIHinge.angle` is in radians, readable and writable; setting it can switch displays. On a physical device a test cannot open a closed hinge. `XCUIDevice.hinge` is `nil` without a hinge. [H] `XCUIHinge.h`, `XCUIDevice.h`
- New in Xcode 27.3. [D] https://developer.apple.com/documentation/xcode-release-notes/xcode-27_3-release-notes
- **It does not work on the iOS 27.1 simulator runtime.** The test fails with `Failed to set hinge angle: Setting hinge angle is unsupported on this device, ignoring.` The 27.1 runtime's `testmanagerd` and `XCTAutomationSupport` contain no hinge support. [S]

---

## 3. Apple guidance (with URLs)

### 3.1 Which SDK gives which behaviour

| Built with | On the Duo | Source |
|---|---|---|
| iOS 26 SDK | Closed: app sits beside the status strip. Open: app is centred with empty space around it | [D] STEPS, TT1 |
| iOS 27.0 SDK | Fills most of the inner display but still stays clear of the status strip on the right | [D] STEPS |
| iOS 27.1 SDK or later (Miago: 27.3) | Uses the whole display; toolbars and tab bars go vertical under the status items | [D] STEPS, TT1 |

- Staff describe the old-SDK case as a compatibility mode: letterboxed at roughly iPhone mini proportions on the outer display. [F] LAB
- Once built with 27.1 you cannot keep a fixed narrow layout; every app is expected to adapt to any scene size. [F] https://developer.apple.com/forums/thread/847836

### 3.2 Size classes and orientation

- Outer display: compact width / regular height in portrait; compact / compact in landscape. Inner display: regular / regular. [D] TT1
- Design target: a compact-width layout for the outer display and a regular-width layout for the inner display cover every pose; no per-pose designs. [D] HIG
- Regular width no longer implies iPad; iPad-only branches keyed on regular width will now run on iPhone. [D] STEPS
- Outer display: interface orientation behaves like any iPhone. Inner display: supported interface orientations are not honoured. [D] TT1
- The same talk also says supported orientations are respected but the app is then scaled on the inner display, including in Split View. [D] TT1. Read together [I]: a restricted app is not rotated to fill; it is scaled.
- There is no sanctioned portrait lock for the inner display. [F] LAB
- Do not use idiom or interface orientation for layout decisions; use size classes and the container's bounds. [D] PREP, TT1
- Avoid `UIScreen.main`; Apple calls it ambiguous on a two-display device and plans to deprecate it. [D] TT1

### 3.3 Vertical controls

- Where: on the outer display in every orientation, and on the inner display in landscape. The inner display in portrait keeps ordinary horizontal bars. [D] BARS, HIG
- Order from the top: Dynamic Island, status items, navigation and toolbar items, tab bar items. [D] BARS
- Requirement: built with Xcode 27.1 or later, and bars supplied by system containers (`TabView`, `NavigationStack`, `NavigationSplitView`; UIKit navigation and tab bar controllers). Hand-built bars are not moved. [D] BARS, TT2
- Side per pose [D] BARS:

| Pose | Vertical controls |
|---|---|
| Closed, portrait | Same side as the camera |
| Closed, landscape | Follow the camera: left or right |
| Tent (partially open, standing on its edges, outer display) | Right |
| Book (partially open, landscape) | Right edge |
| Open, landscape | Right edge |
| Open or folded, portrait | None; bars stay horizontal |

- Split View: each app's controls go on its outer edge, so the left app has them on the left. [D] HIG
- Right-to-left languages: the strip stays on the same hardware side. [D] HIG, TT2. (One forum answer suggests it follows language direction [F] LAB; HIG is the stronger source.)
- Items: those with an icon move to the strip; text-only items and custom views stay in a horizontal bar unless marked `.verticalPreferred`. [D] TT2, BARS
- Give every non-text item both a title and an icon; the title is used in the overflow menu. Keep the ellipsis symbol for the system overflow. [D] BARS, HIG
- Overflow runs bottom to top by default. Back, and a Close button in the cancellation position, never overflow. Pin others with `topBarPinnedTrailing`; raise with `visibilityPriority(.high)`. [D] BARS
- When the strip is short, the toolbar gives way first and the tab bar stays (default). With `.prefersToolbarItems` the tab bar shrinks to a single button for the selected tab. [D] BARS
- Split views: only the detail column's items go vertical; other columns and inspectors keep horizontal bars. [D] PREP, TT2
- Sheets: outer display — the sheet's toolbar is vertical by default. Inner display — centred with horizontal bars; a sheet placed on the trailing side gets a vertical bar. [D] PREP, TT2. (TT6 says inner-display sheets always use horizontal bars; the difference is only the trailing placement case.)
- Apple's general advice is not to override the default placement; full-width layouts are for immersive, non-scrolling screens. [D] HIG
- Safe area: horizontal bars contribute top and bottom insets, vertical bars contribute leading and trailing insets; insets and layout margins are asymmetric, so treat each side independently. [D] TT1
- Custom tab bars are not moved by any API. [F] LAB
- Keyboard accessory bars stay with the keyboard. [D] TT2
- On the inner display the tab bar stays a tab bar unless you opt in to a sidebar. [D] TT1, [F] https://developer.apple.com/forums/thread/847912

### 3.4 The fold

- When partially open, the fold splits the inner display into usable regions and excludes the centre. [D] HIG
- System components adapt: alerts, context menus and sheets move off the fold; split views go to an even 50/50. [D] HIG, TT3
- Grids: prefer an even number of columns. [D] HIG
- Continuously scrolling content (feeds, lists, documents) is not displaced. [D] TT3
- Avoid large layout changes while folding; move only what is necessary. [D] HIG
- Tabletop: media at the top, tappable controls on the stable lower half. [D] TT6
- Audit centred layouts first; consider making them two-column. [D] TT3
- Third-party measurement of the active fold in the wide layout: a 40-pt band from x 455.5 to 495.5, leaving two 455.5-pt pages. [3P] https://getchonky.app/blog/iphone-duo-screen-sizes

### 3.5 Continuity when folding and unfolding

- A fold is a resize and trait change of the **same scene**; the process is not terminated and the scene is not disconnected. [F] LAB
- App state, including text being typed, carries across; apps normally need no manual scroll-position handling. [F] LAB
- Reading the size once at launch is not enough, because a fold resizes the app mid-session. [D] STEPS
- Keep functionality and element state the same on both displays. [D] HIG
- State restoration matters only for real scene disconnects. [F] LAB

### 3.6 Multitasking

- Every app takes part: two apps can sit side by side on the inner display. [D] TT4
- The split is a fixed 50/50; there is no free resizing. [D] TT6, [F] LAB
- New windows can be created only on the inner display. [D] TT4
- A pinned Picture in Picture video shortens the app vertically. [D] TT6
- Apple asks you to test Split View in landscape on either side, and Picture in Picture docked above the app in portrait. [D] PREP
- Half-width in Split View ≈ 469 pt. [3P] getchonky URL. Apple does not state the size classes of a half.

### 3.7 Info.plist and scene configuration

- No Duo-specific Info.plist key exists in Apple's Information Property List index or in any 27.1 header I read. [D], [H]
- `UIRequiresFullScreen` is deprecated and, from iOS 27, no longer prevents resizing; on the Duo the app still resizes on open and close. [D] https://developer.apple.com/documentation/technotes/tn3192-migrating-your-app-from-the-deprecated-uirequiresfullscreen-key, TT1
- From iOS 27, supported interface orientations are a preference, ignored in resizable environments. [D] https://developer.apple.com/videos/play/wwdc2026/278/
- Staff recommend supporting all orientations; an app that supports multitasking must. [F] LAB
- A launch screen entry is mandatory for upload (error ITMS-90870 otherwise). [D] https://developer.apple.com/documentation/technotes/tn3208-preparing-your-apps-launch-screen-to-meet-app-store-requirements
- Scene lifecycle is mandatory with the latest SDKs. [D] WWDC26 session 278. A SwiftUI `App` already satisfies this.
- iPad support is not required; the idiom stays phone. [F] https://developer.apple.com/forums/thread/847945

### 3.8 App Store

- Duo screenshot sizes: 1398 × 2034 or 2034 × 1398 px (outer), 2007 × 2853 or 2853 × 2007 px (inner). [D] https://developer.apple.com/help/app-store-connect/reference/app-information/screenshot-specifications
- Required from April 2027 for apps using the iOS 27.1 SDK or later; a product-page badge marks apps made for iPhone Duo. [D] same. (The news post https://developer.apple.com/news/?id=kkphp5qo words the scope more broadly.)
- App previews keep the standard iPhone video dimensions. [D] https://developer.apple.com/help/app-store-connect/reference/app-information/app-preview-specifications
- From April 2027 uploads must use the iOS 27 SDK or later. [D] https://developer.apple.com/ios/submit/

### 3.9 Camera

- The default front camera is a virtual device that moves between the outer and inner front cameras, so existing front-camera code keeps working. Limits: 1080p at 60 fps, no depth. [D] https://developer.apple.com/documentation/avkit/choosing-a-camera-by-the-direction-it-faces, TT5
- With the device open and flipped, the rear cameras can take selfies; when a rear camera faces forward, mirror the preview yourself. [D] TT5, AVKit article
- The rotation angle also changes when the app moves between displays; use `AVCaptureDevice.RotationCoordinator`, one per camera. [D] AVKit article, [F] https://developer.apple.com/forums/thread/847755
- Reconfigure a single video input instead of a multicamera session; do not call AVFoundation from the direction coordinator's change handler. [D] AVKit article
- Outer-display content during capture is shown only while the device is open, the app is foreground and a capture session runs; the system can withdraw it at any time, so no essential control may live there. [D] https://developer.apple.com/documentation/avfoundation/registering-a-camera-capture-accessory-on-iphone-duo
- The simulator has no camera; Apple says to test capture on a device. [D] same
- The `PhotosPicker` and `UIImagePickerController` pages say nothing about the Duo. [D]

### 3.10 Touch targets

The Duo HIG page does not restate a minimum. The lead measured the system's own vertical tab buttons at 44 × 58 pt. [P] I did not re-read the general HIG figure; keep Miago's existing 44 pt minimum.

---

## 4. Simulator how-to (exact commands)

`U=<simulator-udid>`

| Goal | Command | Status |
|---|---|---|
| Boot / shut down | `xcrun simctl boot $U` / `xcrun simctl shutdown $U` | Ran [S] |
| Screenshot the outer display | `xcrun simctl io $U screenshot --display=1 out.png` | Ran [S] |
| Screenshot the inner display | `xcrun simctl io $U screenshot --display=3 out.png` | Ran [S]; black while closed |
| Screenshot without `--display` | Fails: `Cannot choose between 2 displays. Specify one with --display` | Ran [S] |
| Which display is active | `xcrun devicectl device info displays --device $U` (add `--stream` to follow changes) | Ran [S] |
| Read orientation | `xcrun devicectl device orientation get --device $U` | Ran [S] |
| Rotate | `xcrun devicectl device orientation set --device $U landscapeLeft` (also `portrait`, `portraitUpsideDown`, `landscapeRight`, `faceUp`, `faceDown`); `… orientation rotate --device $U left` | From `--help` only; **not executed** |
| Rotate from inside the app | `scene.requestGeometryUpdate(.iOS(interfaceOrientations: .landscapeRight))` | Compiled in the probe; not executed |
| Build / install / launch | `xcodebuild -project DuoProbe.xcodeproj -scheme DuoProbe -destination "platform=iOS Simulator,id=$U" -derivedDataPath build build`; `xcrun simctl install $U <app>`; `xcrun simctl launch $U dev.probe.duo.all -mode info` | Ran [S] |
| Fold / unfold, official (GUI) | Device Hub (`/Applications/Xcode.app/Contents/Applications/DeviceHub.app`, bundle id `com.apple.dt.Devices`; it replaces Simulator.app in this Xcode). Buttons below the bezel: Closed, Partially Open, Open; Option-drag the slider for any angle | [D] HUB. Buttons **located but not clicked** [S] |
| Fold / unfold, scripted through Device Hub | The buttons are reachable by accessibility: `AXButton` elements whose help text is `Closed`, `Partially Open`, `Open`, identifier `com.apple.dt.coredevicepop.actionbar.control.v68.poses`, inside `group 3 of splitter group 1 of group 1 of splitter group 1 of group 1` of the Duo's window. `Rotate Right` is `…v68.rotate` | Located with System Events [S]; **not clicked**, because simulator probing was stopped |
| Fold / unfold, UI test | `XCUIDevice.shared.hinge?.angle = …`, run with `xcodebuild test-without-building … -only-testing:DuoProbeUITests/DuoProbeUITests/testPlan` | Fails on the 27.1 runtime (2.7) [S]. Presumably needs a newer simulator runtime; none is installed and I did not download one |
| Fold / unfold, `simctl` or `devicectl` | None exists. I checked `simctl help`, `simctl ui`, `simctl io` and every `devicectl device` subcommand | [S]; agrees with [3P] https://objectgraph.com/blog/fold-the-iphone-duo-simulator-from-a-script |
| Device Hub menus | Device > Orientation (six orientations), Controls > Rotate Left / Rotate Right, Device > Show Standby, Device > Enter Resize Mode. No fold menu item | Enumerated with System Events [S] |
| Split View in the simulator | Drag the app by the home indicator to one side | [D] TT1; not tried |
| Resizable scene sessions | `xcrun devicectl device appResize start|set|observe`; `xcrun devicectl device info appResize` | `--help` only; not tried |

### 4.1 Do not do this: powering a display off crashes SpringBoard in a loop

- `xcrun simctl io $U screenConfig --display=1 power off` — my attempt to force the inner display active — crashed SpringBoard at 12:16:58 and left it crash-looping: **16 crash reports**, `SpringBoard-2026-12-27-121703.000.ips` through `SpringBoard-2026-12-27-122031.ips` in `~/Library/Logs/DiagnosticReports`, each raising a "SpringBoard quit unexpectedly" dialog on the Mac. [S]
- First crash: `EXC_BREAKPOINT` in `-[FBSDisplayMode _initWithWidth:height:preferredScale:scaleOverride:refreshRate:gamut:hdr:rotation:virtual:validityCheck:]` ← `-[FBSDisplayConfiguration _initWithImmutableDisplay:originalDisplay:isMainDisplay:assertIfInvalid:]` ← `-[FBSDisplaySource _updateForInitialization:forTransformInvalidation:]` ← `CA::Display::Display::update()`, in the SpringBoard that had been running since boot. That is the display change itself. [S]
- The 15 that followed: the same trap, reached through `-[FBSDisplayMode _copyWithOverrideSize:scale:refreshRate:]` ← `+[SBApplication(Classic) restrictedClassicModeDisplayConfigurationForDisplayConfiguration:classicMode:]` ← `-[SBApplicationSupportServiceRequestContext _main_applyClassicModeLiesIfNecessaryToDisplayContext:]` ← `-[SBApplication _processWillLaunch:]` ← `-[SBMainWorkspace _finishInitialization]` — a relaunched SpringBoard re-registering the apps still running (Settings and `dev.probe.duo.all`). [S]
- `screenConfig --display=1 power on` did not stop the loop; `devicectl` then showed the inner display active and the outer backlight off. `simctl shutdown` followed by `simctl boot` restored a healthy SpringBoard, with no further crashes. [S]
- **About the theory that the portrait-only probe caused this:** `dev.probe.duo.portrait` was built and installed but never launched in any of my runs, and no crash report predates the power-off command. So I have **no** simulator evidence about portrait-only apps, or about which Info.plist configuration puts an app into classic mode. The stack does not say which running app SpringBoard was computing a classic-mode configuration for, or whether that method runs for every app. [S], [I]
- What the documents say about restricted-orientation and old-SDK apps is in 3.1 and 3.2. Consequence for Miago: do not ship portrait-only (6.6).

### 4.1a What worked on 27 December 2026 (Xcode 27.3, iPhone Duo simulator, iOS 27.1)

Observed while auditing Miago on the simulator. [S]

- **Rotate:** Device Hub menu Device > Orientation > Portrait / Portrait Upside Down / Landscape Left / Landscape Right rotates the simulator, and `xcrun devicectl device orientation get` then reports the new value. `xcrun devicectl device orientation set` prints "New Device Orientation" but the orientation does not change, and setting `XCUIDevice.shared.orientation` from a UI test has no effect.
- **Fold:** the Closed and Open buttons under the device in Device Hub switch the active display (`devicectl device info displays` shows which one is active). No SpringBoard crash in about sixty fold and rotate changes.
- **Screenshots from a UI test:** `XCUIScreen.screens` has two entries; index 0 is the outer display and index 1 the inner display. `XCUIScreen.main` is the outer display, so it is black while the device is open.
- **Sizes match the physical device:** folded portrait window 466×678 (safe area 382×644, strip trailing); folded landscape 678×466 (594×432, strip leading in landscape left, trailing in landscape right); open with the device in portrait or upside down 951×669 (867×635, strip trailing); open with the device in either landscape 669×951 (669×835, top inset 82).
- **Fold region when open flat:** `reservedRegions(kind: .division, options: [.includeInactive])` returns an inactive region 40 pt wide at x 455–495 (device portrait) or 40 pt tall at y 373–413 of the safe area (device landscape). This differs from the statement in 3.4 that the region is zero points wide when flat.
- **Sheets when open flat** are centred on the window, across the fold line. The Partially Open pose was not checked.
- **Sheet toolbars on the outer display:** a text-only confirmation item ("Save", "Done") is drawn in the sheet's title bar and disappears with it as soon as the content scrolls; only Close stays, in the strip. Giving the item a `Label` with an icon moves it into the strip, where it stays. `@Environment(\.toolbarVerticalEdge)` is non-nil on this simulator, so the app can keep the plain title on other devices.
- **Swipes from a UI test on the inner display:** `XCUIApplication.swipeUp()` and coordinates taken from the application element do not scroll anything while the device is open; the same gestures on `app.windows.firstMatch` do. A pointer drag in Device Hub scrolls normally, so this is a test-harness limit, not app behaviour.
- **Medium sheets:** the window is only 669 pt tall when open with the device in portrait, and 678 pt on the outer display, so a half-height sheet shows about three rows. Miago uses a taller custom detent (80 % of the available height) when the maximum sheet height is under 700 pt.
- **Back button:** on both displays it is a button with the identifier `BackButton` inside a `Toolbar` element, not inside a `NavigationBar`. The navigation bar element still exists and carries the title.
- **Time picker popover:** after a compact `DatePicker` popover is dismissed by a tap outside it, an element with the identifier `PopoverDismissRegion` (type Other, three times the window size) stays in the hierarchy and absorbs the next tap; the tap after that works. Seen every time on this runtime (iOS 27.1). The same UI test passed on the physical Duo (iOS 27.3.1) earlier, so this may be specific to the simulator runtime; it has not been rechecked on hardware.

### 4.2 Other simulator notes

- Launched headless (no Device Hub window), screenshots showed only the app's first rendered frame while the app's own log kept advancing (timer ticks, hinge callback). Cause not established. Trust the logged values in section 5, not the text visible in the probe screenshot. [S]
- Xcode 27.2 lists as known issues that Duo screenshots and recordings can be black for a few minutes after boot, and that accessibility tools cannot read screen content of a Duo in Device Hub. [D] https://developer.apple.com/documentation/xcode-release-notes/xcode-27_2-release-notes. Matching observation: accessibility traversal of the Duo device canvas hangs; query only the direct children of the action-bar group. [S]
- Most app extensions cannot be run or debugged in the Duo simulator runtime. [D] https://developer.apple.com/documentation/xcode-release-notes/xcode-27_1-release-notes
- Xcode 27.3 previews gained an iPhone Duo category and per-display variants. [D] 27.3 release notes. Not tried.

### 4.3 Probe artefacts

- Project: `<probe folder, not kept>/` (`project.yml` for xcodegen, `Probe/`, `UITests/`, `run.sh`, `plan.sh`, `watch.sh`).
- Screenshots:
  - `<probe folder, not kept>/shots/00-boot-display1-cover.png` — Home Screen, closed: status items, a Dock icon and search in a right-hand strip.
  - `<probe folder, not kept>/shots/00-boot-display3-inner.png` — black.
  - `<probe folder, not kept>/shots/01-info-closed-portrait-cover.png` — probe; purple border = full scene, orange = occlusion regions; the text is the stale first frame.
- Downloaded Apple pages: `<working file, not kept>`.
- Left behind: the probe apps `dev.probe.duo.all`, `dev.probe.duo.portrait` and the UI-test runner are still installed on the Duo simulator (removing them needs a boot). Device Hub was launched by me and is still running; the extra Duo window I opened is closed. The Duo simulator is shut down.

---

## 5. Observed behaviour

### 5.1 Table

| State | Scene size (pt) | Size classes h / v | Safe-area insets | What containers did, other readings | Source |
|---|---|---|---|---|---|
| Closed, portrait, outer display — bare SwiftUI view | 466 × 678 (scene, window and screen equal) | compact / regular | top 0, leading 0, bottom 34, trailing 84 → safe content 382 × 644 at (0, 0) | No container. `toolbarVerticalEdge` `.trailing`; `verticalBarEdge` `.trailing`; container margins leading 20, trailing 0; UIKit `layoutMargins` t0 l20 b34 r84; hinge `closed`, 0.0°; division regions: none, even with `.includeInactive`; occlusion regions (active): (399.7, 29.3, 37 × 37) camera and (382, 0, 84 × 174) status area; interface orientation portrait | [S] |
| Closed, portrait, outer display — Miago with `TabView` | 466 × 678 | not reported | not reported | `TabView` is a vertical, icon-only tab bar at the bottom of the trailing strip; buttons 44 × 58 pt at x = 396; XCUITest sees plain buttons, not a tab bar. Strip from the top: Dynamic Island pill, clock, battery/Wi-Fi | [P], iOS 27.3.1 |
| Closed, landscape, outer display | 678 × 466 [I] | compact / compact [D] | not measured | Strip follows the camera, left or right [D] | [D] TT1, BARS |
| Tent | outer display, landscape [D] | compact / compact [I] | not measured | Strip on the right [D] | [D] BARS |
| Open flat, wide ("landscape") | 951 × 669 [3P], [I] | regular / regular [D] | "0, 0, 34, 84" [3P] | Strip on the right edge; fold region inactive and zero-width [D]. `NavigationSplitView` shows columns; `TabView` stays a tab bar (in the strip) unless a sidebar is opted in [D] | [D] BARS, TT1, TT3; size [3P] randyventures |
| Open flat, tall ("portrait") | 669 × 951 [H], [I] | regular / regular [D] | not measured | Ordinary horizontal bars, no strip [D] | [D] BARS, HIG |
| Partially open, book (wide) | 951 × 669 [3P] | regular / regular [D] | not measured | Strip on the right. Fold active: 40-pt band at x 455.5–495.5 [3P]. Split views go 50/50; alerts, menus, sheets move off the fold; scroll views are not split [D] | [D] HIG, RR, TT3; [3P] getchonky |
| Partially open, laptop / tabletop (tall) | 669 × 951 [I] | regular / regular [D] | not measured | Horizontal bars; fold is a horizontal band [I]; an overlay arrangement puts primary below, secondary above [D] | [D] PREP, TT6 |
| Split View, inner display | half ≈ 469 wide [3P] | not stated by Apple | asymmetric; strip on the app's outer edge [D] | — | [D] HIG; [3P] |
| Picture in Picture pinned (open, tall) | app shortened vertically [D] | — | — | Toolbar overflows more often [D] | [D] TT6, TT2 |
| Fold ↔ unfold transition | live resize of the same scene; size class flips compact ↔ regular; process stays alive [F] | — | — | — | [F] LAB |
| `NavigationStack`, `NavigationSplitView`, `.sheet` detents, `ArrangementView`, in any state | **not observed** | | | The probe has a mode for each (`-mode tabs|split|stack|sheet|cover|margins|arrangement|arrtabs|adaptive|camera`); none was run | — |

### 5.2 The trailing strip on the folded device, explained

What the lead saw is the system's **vertical bar** working as documented.

1. **Why it appears.** Miago is built with the 27.3 SDK (≥ 27.1) and uses `TabView` and `NavigationStack`, so on the outer display the system places bars vertically under the status items. [D] STEPS, BARS
2. **What is in it.** Top to bottom: Dynamic Island, status items, navigation and toolbar items, tab bar items. [D] BARS. That matches pill → clock → battery/Wi-Fi → (toolbar items on screens that have them) → tab buttons. [P]
3. **Why trailing.** In closed portrait the strip is on the camera's side. [D] BARS. The camera's occlusion region spans x 399.7–436.7. [S] Its centre, 418.2, equals the centre of the 44-pt tab buttons at x = 396 (396 + 22 = 418). [I] from [S] + [P]. HIG says the outer camera is vertically aligned with the side controls. [D]
4. **Width.** The strip is the trailing 84 pt: trailing safe-area inset 84, and the status occlusion region is 84 wide starting at x = 382. [S]
5. **Why icon-only.** A vertical bar has a fixed width and flexible item height, which suits symbol-only items. [D] TT2
6. **Why XCUITest sees buttons, not a tab bar.** No Apple statement found; [P] is the only evidence. Give each `Tab` an accessibility identifier and query `app.buttons[…]` rather than `app.tabBars`. [I]
7. **Content safe area in that state.** 382 × 644 pt: x 0–382, y 0–644. Nothing reserved at the top or on the leading side; 34 pt at the bottom for the home indicator; 84 pt trailing for the strip. [S], bare view. System margins inside that: 20 pt leading, 0 trailing, so text runs x 20–382. [S]
8. **Navigation titles and toolbar items.** Items with an icon move into the strip; text-only items and custom-view items stay in a horizontal bar. [D] TT2, BARS. I found no Apple statement on where the navigation **title** is drawn once the other items have moved, and I did not observe it. [I]: a horizontal top bar remains whenever a title or a text-only item needs it, and it then adds a top inset. Check on the device.
9. **Capacity.** [I] from measured numbers: 678 − 174 (status area) − 34 (home indicator) ≈ 470 pt of strip. Four tabs at 58 pt take ≈ 232 pt, leaving room for about four toolbar items in portrait. In closed landscape the whole strip is only 466 pt tall, so with four tabs nearly every toolbar item overflows. Apple confirms the direction: the outer display in landscape overflows more often. [D] TT2
10. **APIs that govern it.**
    - `toolbarVerticalBehavior(.disabled)` on a screen: horizontal bars return, the status bar goes horizontal, and the trailing inset is removed with an animation. [H]
    - `axisBehavior(.horizontalOnly)` keeps one item out of the strip; `.verticalPreferred` lets a custom view in. [H], [D]
    - `toolbarVerticalCompressionBehavior(.prefersToolbarItems)` collapses the four tabs to one button so toolbar actions stay visible; `.prefersTabBar` or automatic keeps the tabs. [H], [D]
    - `visibilityPriority(.high)` (iOS 27.0) decides which toolbar items overflow last. [D]
    - `ContentMarginGuide.container` supplies the asymmetric margins (20 / 0 here). [H], [S]
    - `toolbarVerticalEdge` tells custom views which side the strip is on, or `nil`. [H]
11. **Unfolded and rotated.**
    - Unfolding a portrait-held device gives the wide inner layout, 951 × 669 [3P], [I]. The strip stays on the right edge so the controls remain at the same height as on the outer display [D] HIG; size classes become regular / regular [D].
    - Rotating the open device to tall, 669 × 951: the familiar iPhone layout with horizontal bars [D] TT2 — tab bar at the bottom, navigation bar at the top; a symmetrical safe area is [I].
    - Rotating the closed device to landscape keeps the strip, on whichever side the camera is, and both size classes become compact [D].
12. **What Miago should do so content and its own bottom bars sit beside the strip.**
    - Leave content in the safe area (the SwiftUI default). It then ends at x = 382 and never goes under the strip. Extend only backgrounds, with `ignoresSafeArea()` or `backgroundExtensionEffect()`. [D] TT1, PREP
    - Never size from `UIScreen` or a constant 393; use the container (`GeometryReader`, `containerRelativeFrame`, `onGeometryChange`). [D]
    - Replace fixed symmetric horizontal padding with `contentMargins(for: .container, edges: .horizontal)` on 27.1+. [H]
    - Put a custom bottom action bar in `safeAreaBar(edge: .bottom)` (iOS 26) or `safeAreaInset(edge: .bottom)` **inside** the `NavigationStack`. It is then laid out in the safe area — 382 pt wide here, above the home indicator — and follows the inset when it changes. [I]; not observed beside the strip. In a two-pane arrangement attach it to the pane it belongs to. [F] thread 847790
    - Where it fits, make the action a toolbar item with icon and title (`ToolbarItem(placement: .bottomBar)` plus `.visibilityPriority(.high)`), so the system places it in the strip here and in the bottom bar elsewhere. [D] BARS
    - Do not draw a full-width custom bar pinned to the screen's bottom edge; it would run under the strip. [I]

---

## 6. Recommendations for Miago

### 6.1 Sizes to design and test for

| # | Scenario | Size (pt) | h / v | Bars | Confidence |
|---|---|---|---|---|---|
| 1 | Ordinary iPhone portrait (today's assumption) | 393 × 852 and similar | compact / regular | horizontal | existing |
| 2 | Duo closed, portrait | 466 × 678; content 382 × 644 | compact / regular | strip trailing | [S], [P] |
| 3 | Duo closed, landscape; tent | 678 × 466; content narrower by the strip | compact / compact | strip left or right | [D] classes, [I] size |
| 4 | Duo open, wide | 951 × 669 | regular / regular | strip right | [D], [3P] |
| 5 | Duo open, tall | 669 × 951 | regular / regular | horizontal | [D], [H] |
| 6 | Duo book (4 with an active vertical fold) | two ≈ 455.5-wide pages | regular / regular | strip right | [D], [3P] |
| 7 | Duo laptop / tabletop (5 with an active horizontal fold) | top and bottom halves | regular / regular | horizontal | [D], [I] |
| 8 | Duo Split View half | ≈ 469 × 669 | unknown | strip on outer edge | [3P] |
| 9 | iPhone Mirroring or any resized scene | arbitrary | either | — | [D] |

Miago needs a **compact-width layout** (1–3, probably 8) and a **regular-width layout** (4–7). Scenario 2 is shorter and its content narrower than today's assumption: 382 × 644 against 393 × ~750. Check every screen that relies on that height.

### 6.2 Layout strategy

- **Root:** keep the four-tab `TabView`; the system moves it into the strip and back. No custom tab bar. No sidebar opt-in for four tabs.
- **Per tab:** keep `NavigationStack` in compact width.
- **List → detail flows** (pets, records): `NavigationSplitView`. It collapses to one pane on the outer display and balances itself around the fold. [D] HIG
- **Screen plus companion content** (today summary + timeline, chat + pet card, capture preview + controls): `ArrangementView` inside the `NavigationStack`, never inside a `ScrollView` or `List`; let each pane scroll on its own. Use `.split` on both axes so the tall inner layout stacks the panes instead of hiding the secondary; use `.split.axes(.horizontal)` only where the secondary is reachable some other way. [D]
- **Single-column forms and feeds:** keep a readable-width cap (≈ 560–600 pt) in compact width. In regular width do **not** centre one narrow column on the wide layout — the centre is where the fold is. Use two columns, or let the column fill one side. [D] TT3, [I]
- **Grids:** even column counts in regular width (2 or 4). [D] HIG
- **Custom drawing or hand-placed controls:** read `proxy.reservedRegions(kind: .division)` and keep interactive elements out of `frame`. Staff also warn that touches under the camera region can be unreliable. [D], [F] LAB
- **Margins:** `contentMargins(for: .container, edges: .horizontal)` on 27.1+, `.padding(.horizontal)` below.
- **Toolbars:** every item gets `Label(title, systemImage:)`; primary action `.visibilityPriority(.high)`; items that switch between text and icon `.axisBehavior(.horizontalOnly)`; editor-like screens `.toolbarVerticalCompressionBehavior(.prefersToolbarItems)`; no ellipsis symbol of your own.
- **Sheets:** standard `.sheet`. On the outer display a sheet's toolbar goes vertical; for a short sheet whose only control is Close, use `.toolbarVerticalBehavior(.disabled)`. [D] BARS. How Miago's detents look on either display is unverified.
- **Never** branch on idiom, model name or interface orientation; branch on size class, container size and reserved regions.

### 6.3 Keeping state across fold and unfold

The scene and process survive [F]; what can be lost is SwiftUI view identity [I].

- Hold tab selection, each tab's `NavigationPath`, list selection, draft form text and sheet flags in an `@Observable` model (or `@SceneStorage`) owned **above** any view that switches on size class.
- Prefer containers that adapt internally (`NavigationSplitView`, `ArrangementView`, `ViewThatFits`, `AnyLayout`) over `if regular { A } else { B }`; an `if/else` between two hierarchies recreates `@State`, scroll position and focus on every fold.
- Do not cache sizes at launch or in `onAppear`.
- Make `onAppear`/`task` work idempotent (camera sessions, loads), since a hierarchy swap re-runs it.
- Keep `@SceneStorage` or `NSUserActivity` restoration for real scene disconnects.

### 6.4 Camera capture screen

- Preview full-bleed (`ignoresSafeArea()`), controls inside the safe area. On the closed device controls therefore end at x = 382 unless the screen opts out of the strip.
- The capture screen is a candidate for `.toolbarVerticalBehavior(.disabled)` (immersive, non-scrolling), but then keep controls clear of the Dynamic Island and status area yourself. [D] HIG. Decide once per screen.
- Structure it as `ArrangementView { controls } secondary: { preview }` with `.arrangementViewStyle(.overlay)`: flat → controls over the preview; tabletop → preview on the top half, controls on the bottom half, which is Apple's tabletop pattern. [D] PREP, TT6. Not run.
- Use `AVCaptureDevice.RotationCoordinator` for preview and capture rotation and recreate it when the camera changes; never derive rotation from interface orientation. [D]
- If Miago only needs the camera facing the pet: use `AVCaptureDeviceDirectionCoordinator` and pick from `backwardFacingDeviceDescriptors`; when a rear camera faces the user, mirror the preview manually. [D]
- Optional: `CameraCaptureAccessory` to show something on the outer display, facing the pet, while shooting with the device open. Enhancement only. [D]
- `PhotosPicker`: no Duo-specific guidance exists. Assume the system picker adapts and check it in scenarios 2, 4 and 6 on the device. Unverified.
- All of this needs a real device; the simulator has no camera.

### 6.5 Testing

- Give tabs and toolbar items accessibility identifiers; on the folded device the tab buttons are plain buttons. [P]
- UI tests can fold with `XCUIDevice.shared.hinge?.angle`, but not on the 27.1 simulator runtime, and on hardware a test cannot open a closed device. [H], [S]
- Prepare App Store screenshots at 1398 × 2034 and 2007 × 2853 (or the landscape equivalents) before April 2027. [D]

### 6.6 Info.plist

| Key | Recommendation | Why |
|---|---|---|
| `UISupportedInterfaceOrientations` | All of portrait, landscape left, landscape right (upside down optional) | The inner display does not honour a restriction and a restricted app is scaled there; multitasking requires all orientations [D] TT1, [F] LAB |
| `UILaunchScreen` | Present | Required for upload [D] TN3208 |
| `UIApplicationSceneManifest` | Leave to the SwiftUI `App` lifecycle; multiple scenes not needed | Scene lifecycle is required; extra windows are optional and inner-display only [D] |
| `UIRequiresFullScreen` | Do not add | Deprecated; no longer prevents resizing [D] TN3192 |
| `UIDeviceFamily` | iPhone only is fine | Idiom stays phone [F] |
| Duo-specific key | None exists | [D], [H] |

### 6.7 Code sketch

Compiled against the iOS 27.3 SDK with deployment target iOS 26.0 and Swift 6 (`** BUILD SUCCEEDED **`); **not run** on any device or simulator. Source: `<probe folder, not kept>/Probe/AdaptiveContainer.swift`.

`AdaptiveColumns` is one scrolling column in compact width and on iOS 26 / 27.0, and a fold-aware two-pane arrangement in regular width on iOS 27.1+. The branch changes view identity when the size class flips, so pane state must live in a model passed in from above (6.3).

```swift
import SwiftUI

struct AdaptiveColumns<Primary: View, Secondary: View>: View {
    var primaryRatio: CGFloat = 0.42
    var readableWidth: CGFloat = 600
    @ViewBuilder var primary: Primary
    @ViewBuilder var secondary: Secondary
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    var body: some View {
        if #available(iOS 27.1, *), horizontalSizeClass == .regular {
            ArrangementView {
                ScrollView {
                    primary
                        .containerHorizontalMargins()
                }
                .splitArrangementLayoutRatio(primaryRatio)
            } secondary: {
                ScrollView {
                    secondary
                        .containerHorizontalMargins()
                }
            }
            .arrangementViewStyle(.split)
        } else {
            ScrollView {
                VStack(spacing: 0) {
                    primary
                    secondary
                }
                .frame(maxWidth: readableWidth)
                .frame(maxWidth: .infinity)
                .containerHorizontalMargins()
            }
        }
    }
}

extension View {
    @ViewBuilder func containerHorizontalMargins() -> some View {
        if #available(iOS 27.1, *) {
            contentMargins(for: .container, edges: .horizontal)
        } else {
            padding(.horizontal)
        }
    }

    @ViewBuilder func horizontalBarsOnly() -> some View {
        if #available(iOS 27.1, *) {
            toolbarVerticalBehavior(.disabled)
        } else {
            self
        }
    }

    @ViewBuilder func keepsToolbarItemsBeforeTabs() -> some View {
        if #available(iOS 27.1, *) {
            toolbarVerticalCompressionBehavior(.prefersToolbarItems)
        } else {
            self
        }
    }
}
```

Usage inside a tab, with a bottom action bar in the safe area, a toolbar action, and a text/icon toggle kept out of the strip. Attached to `AdaptiveColumns` as here, the bar is pinned below the whole container in both branches, so in the two-pane case it spans both panes [I]. To keep it on one side of the fold it has to be attached to a pane's `ScrollView` inside the arrangement (the DTS-confirmed pattern, thread 847790), which means giving `AdaptiveColumns` a per-pane bar slot; attaching it to `primary` itself would put it inside the scrolling content in the compact branch.

```swift
NavigationStack {
    AdaptiveColumns {
        TodaySummary(model: model)
    } secondary: {
        TodayTimeline(model: model)
    }
    .navigationTitle("Today")
    .safeAreaBar(edge: .bottom) {
        Button("Log a meal", systemImage: "plus") { model.logMeal() }
            .buttonStyle(.borderedProminent)
    }
    .toolbar {
        ToolbarItem(placement: .primaryAction) {
            Button("Add record", systemImage: "plus") { model.addRecord() }
        }
        selectItem
    }
}
```

```swift
@ToolbarContentBuilder private var selectItem: some ToolbarContent {
    if #available(iOS 27.1, *) {
        ToolbarItem(placement: .topBarTrailing) { selectButton }
            .axisBehavior(.horizontalOnly)
    } else {
        ToolbarItem(placement: .topBarTrailing) { selectButton }
    }
}
```

For a hand-built two-part view that must not straddle a vertical fold (the compiled file has a fuller version, `FoldAvoidingPair`):

```swift
GeometryReader { proxy in
    let fold: CGRect? = {
        if #available(iOS 27.1, *) {
            return proxy.reservedRegions(kind: .division).map(\.frame).first
        }
        return nil
    }()
    HStack(spacing: 0) {
        leadingContent
            .frame(width: fold?.minX ?? proxy.size.width / 2)
        Color.clear
            .frame(width: fold?.width ?? 0)
        trailingContent
            .frame(maxWidth: .infinity)
    }
}
```

---

## 7. Open questions / unverified

1. **Every state except closed-portrait is unobserved by me.** Inner display sizes (951 × 669, 669 × 951), their safe-area insets and margins, the fold region's frame, and landscape on the outer display come from Apple's prose, the device profile, third-party measurements or inference.
2. **No container was observed in the simulator.** How `TabView`, `NavigationStack` (especially the navigation title beside the strip), `NavigationSplitView`, `.sheet` detents and `ArrangementView` render is unverified, apart from the lead's `TabView` observation on hardware.
3. **`AdaptiveColumns` has only been compiled.** Unknown: what `.split` does at 669 × 951 with a ratio set, whether the ratio is overridden when the fold is active, and what `splitArrangementAxis` reports when only the primary is shown.
4. **`safeAreaBar(edge: .bottom)` beside the strip** — expected 382 pt wide on the closed device; not observed.
5. **Size classes of a Split View half** (≈ 469 pt): Apple does not say.
6. **Division region when closed.** The `ReservedRegion` page says a division is active when the device is partially open or closed; PREP says there is none when closed or fully open. On the closed outer display I got no division region at all, active or inactive. [S] So the outer display has none; the wording for the inner display remains contradictory.
7. **Portrait-only behaviour and "classic mode".** Not tested (4.1). Apple's statements differ in wording (3.2).
8. **Sheets on the inner display with trailing placement:** PREP says vertical bar, TT6 says always horizontal.
9. **Screenshot requirement scope:** apps using the iOS 27.1 SDK or later (specifications page) versus all submissions (news post).
10. **Hinge thresholds** for `partiallyOpen` and `fullyOpen`: unpublished.
11. **Fold control from the command line:** the Device Hub buttons are scriptable in principle (located, not clicked). `XCUIHinge` needs a simulator runtime newer than 27.1; that is a multi-gigabyte download I did not start. Third-party tools (`hinge`, `devicehubctl`) rely on private interfaces; I ran none.
12. **Touch ID versus Face ID** on the real device: taken from the simulator profile only.
13. **Simulator runtime versus device OS:** my measurements are iOS 27.1 (simulator); the physical device runs 27.3.1. The one overlapping number, 466 × 678, agrees.
14. **iOS 27.1 release notes** returned 404; the iOS 27.2 and 27.3 notes contain no Duo text.
15. **Forum content** was read through a search-extract tool; threads 847838 and 847961 could not be read reliably and are not used here.
16. **Minimum touch target:** general HIG figure not re-read in this session.
