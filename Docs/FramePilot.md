# Glintwake screenshots with FramePilot

FramePilot runs locally from `../FramePilot`. Each scene fixes its board style,
palette and lighting independently of saved or system appearance. Capture both
`en-US` and `ru-RU` with the same scene order.

## Prepare

```sh
xcodegen generate
sh Scripts/framepilot.sh prepare
```

This builds the local CLI and inspects the project/device inventory. It does not
launch apps, boot simulators or capture screens. Ignored machine-specific configs:

- `Build/FramePilot/ios.json`: large iPhone + 13-inch iPad, scenes mode.
- `Build/FramePilot/macos.json`: native Mac, opt-in `Glintwake Screenshots` UI-test scheme.
- `Build/FramePilot/ios-duo.json`: both Duo displays, when its runtime is installed.

Override `FRAMEPILOT_ROOT` or provide `FRAMEPILOT_CLI` for an existing executable.
The scene JSONs can also be opened in FramePilot's GUI. Re-run prepare after moving
the repositories or changing simulators. It fails if required mobile families are
missing rather than silently generating an incomplete set.

## Capture

```sh
sh Scripts/framepilot.sh capture ios
sh Scripts/framepilot.sh capture macos
sh Scripts/framepilot.sh capture ios-duo
```

Results and diagnostics are stored in unique directories under
`Build/FramePilot/Runs`. Mobile capture uses disposable simulators; do not point
captures at a physical device. Mac capture needs an unlocked GUI session and UI
Automation permission for Xcode/Test Runner. Close your regular Glintwake before
Mac capture because XCTest launches and terminates this app's bundle identifier.

Only the dedicated screenshot scheme includes `ScreenshotTests`; ordinary
Glintwake tests and Archive do not run captures. Archive remains Release. Build
capture adapters without launching UI:

```sh
xcodebuild -project Glintwake.xcodeproj -scheme 'Glintwake Screenshots' \
  -configuration Debug -destination 'platform=macOS' \
  -derivedDataPath Build/FramePilot/Verification CODE_SIGNING_ALLOWED=NO build-for-testing
```

## Five game scenes

| Argument | Content |
| --- | --- |
| `--screenshot-scene=gameplay` | Medium puzzle after two solution moves, Classic / Mint / Night |
| `--screenshot-scene=planning` | Hard puzzle with a next-move hint, Keycaps / Ice / Day |
| `--screenshot-scene=appearance` | Appearance sheet, Blueprint / Sand / Day |
| `--screenshot-scene=victory` | Medium puzzle solved in the minimum moves, Pond / Mint / Night |
| `--screenshot-scene=difficulty` | Difficulty sheet with illustrative solved counts, Glass / Twilight / Night |

These are fixed, solver-verified boards shown by the ordinary game UI. There is no
special marketing view. Fixtures and screenshot argument handling are inside
`#if DEBUG`. Scenes disable game persistence and audio and do not load saved player
progress; they never overwrite the normal save, sound or appearance preferences. Unknown scene
names remain isolated and do not expose readiness. Release ignores screenshot and
UI-test arguments. `Scripts/verify-release.py` scans built Release bundles for them.

Readiness markers are `screen.<scene>`. The appearance and difficulty markers
belong to the actual sheets. iOS scenes mode uses a four-second settle (twelve seconds for Duo) and pixel stability checks, so
visual inspection is still necessary. Mac XCTest explicitly waits for readiness
and the 1280×800-point window before attaching a real window screenshot. Its
attachments are named `framepilot-<scene>` and kept always.

## Export

Pass the successful runs together. The exporter accepts split runs when every
run matches its own configuration and each included display has all ten scenes
across the two languages.

```sh
python3 Scripts/export-store-screenshots.py \
  Build/FramePilot/Runs/<ios-run> Build/FramePilot/Runs/<duo-run> \
  Build/FramePilot/Runs/<mac-run>
```

The exporter checks completeness, opaque PNGs, supported dimensions and visible
app content before
copying files into `AppStore/screenshots/<family>/<language>`. It refuses failed,
partial or duplicate matrices. Review every selected screenshot; do not submit
black/empty frames, stale UI, device permission dialogs or warning-sized exports.
No resizing, compositing or simulated UI is performed by this workflow.
The local Swift/ImageIO content check ignores the top/right status areas and
rejects an otherwise black launch frame. It does not verify scene correctness;
visual review of all selected images remains required.

The full matrix has 50 images, 30 for iPhone/iPad/Mac and 20 for both Duo displays.

## Duo posture preparation

`capture ios-duo` requires an interactive terminal. FramePilot creates a disposable
simulator per display and pauses with its exact name and UUID. Select that simulator
in Xcode's Device Hub, choose **Closed** for `primary` or **Open** for `primary-1`,
and wait for the selected screen to render. Only then press Enter in the capture
terminal. The second display uses a different temporary simulator; do not change
an existing personal simulator or confirm a black screen. Ctrl-C cancels with cleanup.
Posture preparation has a ten-minute timeout. The same configs work in FramePilot's
GUI using its display-ready confirmation.

Duo exports are stored under `AppStore/screenshots/iPhone-Duo/<display>/<language>`.
The exporter independently checks native sizes: outer 1398×2034, inner 2007×2853,
including their landscape equivalents. FramePilot's generic iPhone validator
currently emits a size warning for Duo; only that exact known warning is accepted
after checking the selected Duo display's dimensions. Other warnings still fail.
No image is resized to satisfy a screenshot slot.

### Checking gameplay on both displays

Run `GlintwakeUITests/testResultFitsCurrentWindowAndReturnsToTheSameBoard`
on the active display in each pose. In Xcode 27.2, setting
`XCUIDevice.orientation` alone can leave the Duo window on the same display.
Select **Closed** or **Open** in Device Hub and check the visible window.
For a live handoff, exhaust the moves, unfold the device, retry, win, fold
it back and undo. The board may refit the new window. Within one window the
result must replace the controls without moving the board. The current attempt
and collected items should survive each handoff.

## Verification records

See the [release checklist](../AppStore/release-checklist.md) and
[screenshot inventory](../AppStore/screenshots/README.md) for capture sources and
verification. Keep simulator checks separate from physical-device testing.
