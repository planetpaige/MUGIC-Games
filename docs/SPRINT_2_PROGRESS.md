# Sprint #2 progress log

## 2026-12-05 — Direction preferences for mirrored sensor input

Player hardware feedback reported left/right turning and upward/downward looking felt reversed. Guided setup now defaults `invert_yaw` and the new `invert_look_pitch` to true, with visible toggles to change either convention. These defaults respond to the reported grip/orientation; they are not a new universal parser convention. The existing diagnostic kitchen shortcut retains its prior default directions.

Changed `MugicPlayerInput.gd` to separate vertical-look inversion from forward/back walking inversion, including calibration-profile transfer. The parser and cooking gesture detectors are unchanged. `CalibrationTutorial.gd` / `.tscn` now expose clearly named direction controls before calibration, throughout practice and at Ready, synchronize the toggle states with the mapping, and explain what to do when the dot moves the wrong way. The options are below the navigation buttons in the scrollable setup screen. A direction change clears the current lesson result and requires neutral again. `Kitchen.gd` / `.tscn` expose matching controls and restore the selected values on handoff. Preferences remain session-only; keyboard directions are unaffected.

Extended `test_calibration_tutorial.gd` with both yaw/pitch conventions, actual marker direction, independent forward walking, neutral rearming, recenter preservation, default-toggle synchronization and kitchen-setting transfer. Updated the implementation spec and current-task scope. Physical MUGIC retesting remains necessary to confirm the new defaults with the player's device and grip.

Verification: Godot 4.7.2 onboarding suite **138 checks, 0 failures**; kitchen movement suite **78 checks, 0 failures**. Visually inspected the standalone setup screen and confirmed the four direction controls are visible before calibration, with turning and look reversal enabled. `git diff --check` passed. Headless runs retain the environment’s macOS certificate lookup diagnostic.


## 2026-12-05 — Fixed blank screen after BLE connection

The BLE Scan signal still calls `_on_enter_device_name()`, and a successful device connection calls `open_calibration_tutorial()`. The blank screen came from the tutorial's UI parent: its full-rect `Control` was attached directly to the connection scene's `Node2D`, producing a zero-sized tutorial/background and a zero-height scroll area. The previous standalone visual check did not exercise this parent hierarchy.

Updated `scripts/ConnectionManager.gd` to put the tutorial under the existing `CanvasLayer`, so its anchors use the viewport. Closing removes it from its actual parent and restores the connection UI. BLE transport, parser and LAN code are unchanged.

Extended `tests/test_calibration_tutorial.gd` to check both connection scenes at 1152×648 and 800×600, including resize, repeated opening, visible title/keyboard controls and subscription cleanup. The expanded suite reproduced **32 layout failures before the fix**, then passed **124 checks with 0 failures** afterward. Existing synthetic-input, keyboard and kitchen-handoff coverage runs in that same suite. `git diff --check` passed. The headless run still reported the environment's macOS certificate lookup diagnostic.

Also launched the actual startup connection scene, opened setup through its button, visually confirmed the full calibration screen, and used Escape to return to connection setup. This verifies the same screen-opening method used by the BLE callback; a physical MUGIC connection/calibration was not performed.


## 2026-12-05 — Calibration and movement onboarding

### Behavior and scope

Added a local setup scene after device connection (while the connection screen is visible), also reachable through **Controller setup & practice** in both connection scenes. It checks for a live stream, asks the player to hold a comfortable resting pose, calls the existing parser calibration, and teaches basic movement before entering the kitchen. The ten steps cover forward/back, left/right, turning, Walk/Look switching, looking up/down and an egg-cracking flick. This introduces the existing movement prototype; it does not settle final station navigation or implement the complete recipe tutorial.

Practice uses `MugicPlayerInput.gd` and `EggCrackingMovement.gd`. Players get text prompts, a live movement marker, progress, success feedback, retry, skip-practice after calibration, recenter/restart and Back. Keyboard practice is explicit and does not mark a device calibrated. It enters a keyboard-only kitchen even if BLE packets arrive.

A stable hold defaults to 1.5 seconds, at least ten samples, a 3-degree maximum orientation deviation from the hold anchor, and an acceleration-vector tolerance of 0.5 in the existing parser's sensor units. Practice accepts the requested normalized direction at 0.35 for 0.25 seconds. These values are provisional hardware-tuning defaults, not validated accessibility settings. The egg exercise uses one flick, matching the current standalone egg and Joy's scene overrides; the reusable egg script still defaults to two flicks.

The kitchen inherits the calibrated reference and inversion choices. Guided setup disables periodic automatic recentering so sustained movement keeps its reference. The older **Kitchen Movement Test** shortcut keeps its configurable automatic-recenter behavior and three-second default. C remains an explicit kitchen recenter. Data loss during setup clears readiness and requests calibration again; a disconnect before deferred Continue prevents the handoff. Calibration/preferences are not saved across application launches.

### Files and integration

- Added `scenes/CalibrationTutorial.tscn`, `scripts/CalibrationTutorial.gd` (and UID), and `tests/test_calibration_tutorial.gd`.
- Updated `scripts/ConnectionManager.gd` and both connection scenes to open, close and route input through setup while retaining the existing BLE owner. The pre-existing untracked `scenes/ConnectionManager.tscn` was preserved and received the same setup button as the tracked startup scene.
- Extended `scripts/MugicPlayerInput.gd` with explicit neutral-reference and local calibration-profile transfer methods; existing mapping defaults remain intact.
- Updated `scripts/Kitchen.gd` and `scenes/Kitchen.tscn` with explicit keyboard-only routing/status.
- Revised the implementation specification, README and current-task scope to reflect existing kitchen movement, egg/mixing/timing prototypes, the new onboarding flow and outstanding recipe integration.
- `MugicParser.gd`, BLE transport, `NetworkManager.gd`, `main.gd`, and LAN host/join/waiting-room code were not changed. The pre-existing egg-animation resource edit was left intact.

The teammate owns LAN connection setup. The reusable scene exposes `calibration_requested`, `completed(profile)` and `back_requested`, accepts parsed dictionaries through `apply_motion(data)`, and invalidates device readiness through `clear_motion()`. The current connection owner sends completion into the local kitchen. Later LAN integration should consume that result as local input readiness, return to the lobby, and let the host gate shared start on both peers' connection/readiness/role state. Neutral pose and calibration settings stay local; no readiness RPC or shared game start is implemented here. The exact profile/callback contract is documented in section 9 of the specification.

### Checks actually performed

- Godot 4.7.2 headless onboarding suite: **88 checks, 0 failures**. Uses the real parser and startup scene with BLE initialization disabled. Covers stable/moving/malformed/stale input, all device lessons, neutral-reference preservation, inversion transfer, wrong-direction rejection, readiness loss, disconnect during deferred handoff, one completion, three complete keyboard runs, input-source switching and scene subscription cleanup.
- Existing movement suite: **134 checks, 0 failures**.
- Existing kitchen movement suite: **78 checks, 0 failures**.
- Existing timing suite using its documented `--fixed-fps 60` option: **47 checks, 0 failures**. Initial runs without that option failed the frame-count-based animation landing check; no timing/gameplay code was changed.
- `git diff --check` passed.
- Opened the standalone tutorial in a visible Godot window, inspected the calibration and keyboard-practice layout, and completed the first keyboard lesson with W. This was not a full manual walkthrough or hardware test.
- The first editor import reached completion but could not save editor settings under the sandbox; the elevated retry was interrupted. Runtime suites loaded the scenes/scripts directly. Headless runs reported the environment's macOS system-certificate lookup diagnostic. The initial editor import also reported the existing GDBLE hot-reload limitation. These are not reported as a clean editor/export validation.

Reproduce local suites from the repository root (replace `Godot` with the installed executable):

```sh
Godot --headless --path mugic-project --script res://tests/test_calibration_tutorial.gd
Godot --headless --path mugic-project --script res://tests/test_movement.gd
Godot --headless --path mugic-project --script res://tests/test_kitchen_movement.gd
Godot --headless --path mugic-project --fixed-fps 60 --script res://tests/test_timing.gd
```

### Remaining verification

Physical MUGIC/BLE, two-computer LAN integration and exported platform builds were not tested. Hardware retest should confirm the steady-hold tolerances, comfortable directions/inversions, flick detection, no unintended movement on entering the kitchen, continuous BLE after Back/reopen, and readiness invalidation/recalibration after device loss. Recipe-specific gesture teaching, persistent profiles and the complete ingredient-to-results flow remain future work.


## 2026-11-19 — Plain-language descriptions of lemonfish3's commits

Reviewed the locally available Git history through `39d5e51`. This account has eight commits in the main branch history, covering October 30 through November 17, plus two November 5 recovery snapshots reachable through local references. Dates below use America/Los_Angeles time. These descriptions explain the changes recorded in each commit and give the team a readable account of the work leading into the first playable cooking loop.

### October 30 — Created Joy's testing scene

Created an empty 3D scene as a dedicated place to develop and try MUGIC interactions. Added a console message reporting whether Bluetooth initialization succeeded and any returned error, making connection problems easier to investigate. The scene initially contained only a `Node3D` root. [Commit dfe5723 — Adding joy's scene](https://github.com/planetpaige/MUGIC-Games/commit/dfe5723c29a7516f03ce86392a5a499c3928c9b9)

### November 4 — Built the basic 3D test environment

Added a visible cube, a rigid body with a box collision shape, a camera, and a directional light to Joy's scene. This established the basic environment for observing device movement in 3D. Also commented out a disconnect log statement that accessed the device's name. [Commit 090aca1 — setup 3d scene](https://github.com/planetpaige/MUGIC-Games/commit/090aca19fb70279c7a0cfa02ca5432fc2f666678)

### November 5 — Connected MUGIC orientation to the test cube

Added a Movement Test Scene button to the connection screen. Opening the test calibrates the device using the available sensor data, creates one copy of Joy's scene, and forwards parsed motion through the `motion_updated` signal. The cube uses pitch, yaw, and roll values to rotate around its three axes. The connection manager stays alive as the test scene's parent, and repeated button presses reuse the existing scene. A `LoadTestScene.gd` script was also introduced as an empty `Node` placeholder. [Commit e2be471 — Rotating cube testing scene](https://github.com/planetpaige/MUGIC-Games/commit/e2be471972669628e2619ffd0ca4f607866a2e51)

### November 10 — Added reusable movement and egg cracking

Created `MugicMovement.gd` to handle orientation, gesture cooldowns, keyboard input, and reset behavior for reusable 3D interactions. Added `EggCrackingMovement.gd` to count flicks within a configurable time window, clear incomplete sequences after a timeout, and report completion once per egg. The test scene gained progress text, a yellow completion color, and a reset button with an R shortcut. Space provides a keyboard equivalent for testing. [Commit b34bebc — Egg Cracking Movement](https://github.com/planetpaige/MUGIC-Games/commit/b34bebc8f36b8c9b1adeef4abe55621943d95389)

The script defaults to two flicks within 1.5 seconds. The committed Joy's scene overrides those values to one flick and a 3-second window. This distinction matters when reproducing the earlier hardware-feedback notes below. The same commit added movement regression tests, the implementation specification, coding-agent instructions, and this sprint log.

### November 15 — Added mixing and organized the project

Created a mixing interaction that counts alternating strokes on a configurable yaw or roll axis. It measures angular travel across the ±180° boundary, requires a reversal after each accepted stroke, fills progress over six strokes by default, and stops accepting actions after completion. Space simulates strokes, and reset clears the accumulated movement and progress.

Joy's scene gained a placeholder bowl, batter, spoon, progress bar, and a button for switching between mixing and egg cracking. The active test receives the input, and the spoon changes position around the bowl as progress advances. Scripts moved into `scripts/`, scenes moved into `scenes/`, and minigame scripts moved into `scripts/Mini Games/`. Scene, player-spawning, and test references were updated for those paths. Tests were extended to cover mixing, restarting, switching activities, and simulated parser input. [Commit a8a0b7a — Mixing movement and organize folder](https://github.com/planetpaige/MUGIC-Games/commit/a8a0b7af88638339a644fbecd1557618f436f7ba)

### November 17 — Improved mixing tests and adjusted sensitivity

Set Joy's mixing threshold to 10° per stroke and rotated the scene light to illuminate the bowl. Updated the tests to calculate their simulated movements from the configured threshold and required stroke count. This lets the same checks exercise jitter rejection, direction changes, angle wrapping, and completion as the Inspector tuning changes. [Commit 187f34d — add tests](https://github.com/planetpaige/MUGIC-Games/commit/187f34d9f77f46b98ae852ce06545e56d3690d8d)

### November 17 — Added the low-poly kitchen and reusable props

Imported the Low Poly Kitchen Furniture asset package, including 31 OBJ models, their Unity prefab descriptions, and two textures. Added a batch converter that creates editable Godot prop scenes with a `Node3D` root, a model child, and an assigned material. Existing generated scenes and materials are preserved when the converter runs again. Its conversion logic supports this package's single-mesh prefabs with identity transforms.

Added a shared texture material for 22 props and a Godot tint shader/material for nine cabinet and shelf props. The shader recreates the package's color-mask calculation. Saved all 31 reusable prop scenes under `mugic-project/scenes/props/`.

Assembled `Kitchen.tscn` with a floor, wall, camera, directional light, stove, refrigerator, table, sink, range hood, and upper and lower cabinets. This supplies the visual setting for the cooking prototype. The same commit raised Joy's mixing threshold from 10° to 25° per stroke. [Commit 56dd670 — Kitchen Environment Setup](https://github.com/planetpaige/MUGIC-Games/commit/56dd6703d708d30c041947bcd9d2bed0044b0597)

### November 17 — Integrated the team's menu work

Merged the kitchen work with PartiNoone's `919fe0d` commit, bringing in `Main.tscn`, `MainMenu.tscn`, menu scripts, and an autoload containing shared navigation signals. The menu contribution is authored by PartiNoone, and lemonfish3's merge incorporates it into the shared branch. The main controller's screen-opening methods remain placeholders. [Commit 39d5e51 — Merge main](https://github.com/planetpaige/MUGIC-Games/commit/39d5e51650a75478c6d2346785488267bb000ccd)

### November 5 recovery snapshots

Two additional local commits, `edb8cc9` and `9cdb341`, record a GitHub Desktop index snapshot and its associated saved working state. Both contain the same early level-selection scaffolding, an `item_list.gd` script extending `ItemList` and an empty `level_selection.tscn` with a `Node2D` root. They are outside the main branch ancestry and represent one saved work item.

### Status of the first playable loop

The reviewed commits provide connection and motion-input foundations, repeatable egg-cracking and mixing tests, a reusable prop library, and an assembled kitchen environment. Completing the requested loop still requires a connected single-player flow for choosing keyboard or device mode, collecting an egg, carrying and placing it at the stove, cracking it in context, completing a cooking timing minigame, and showing results with replay.

At the reviewed revision, Joy's scene uses 25° yaw strokes with six strokes per mix and one flick per egg. The underlying scripts retain configurable defaults of 30° for mixing and two flicks within 1.5 seconds for cracking.

This documentation update was checked against commit diffs, scene settings, and branch ancestry. Earlier test results below retain their original dates and scope. Runtime, physical-device, multiplayer, and exported-build checks were not rerun for this documentation update.

## 2026-11-10 — Hardware feedback: accidental egg cracking

### Report and chosen fix

- User hardware testing found that small movements triggered the original one-flick egg interaction too easily.
- Implemented the proposed multiple-flick approach: **two distinct accepted flicks within 1.5 seconds** now crack an egg. One accidental flick only produces partial progress, which expires automatically. The time window is measured from the first accepted flick, not extended by subsequent flicks.
- Kept the existing parser energy threshold at 60 and preserved shared movement/BLE behavior. This change adjusts egg interaction rules; it does not make the sensor or global flick detector less sensitive. Raising the shared threshold remains a separate tuning option if device testing shows that two accidental flicks are still common.

### Files and behavior

- `mugic-project/EggCrackingMovement.gd`: added exported `required_flicks` (default 2) and `flick_window_seconds` (default 1.5), a counter, timeout, and `flick_progress_changed(count, required)` signal. Accepted partial progress consumes the existing 0.25-second action cooldown. A held spike cannot count twice. Reset clears both completion and partial progress; completion still emits once per egg.
- `mugic-project/MovementTest.gd`: shows live `0/2`, `1/2`, and completion feedback. Keyboard testing follows the same sequence rules: two separate Space presses, at least 0.25 seconds apart, within 1.5 seconds. R/Reset egg starts fresh.
- `mugic-project/tests/test_movement.gd`: updated previous one-flick expectations and added sequence/cooldown/timeout/configuration regression coverage.
- For reuse, continue sending input through `apply_motion()` or `handle_action()`. `crack_egg()` is the terminal completion callback; calling it directly intentionally bypasses sequence counting.

### Validation and retest

- Godot 4.7.2 headless behavior suite: **44 checks passed, 0 failures**, exit code 0. Checks include single/held/rapid flick rejection, two-flick completion, expiration with HUD reset, late second flick starting a new sequence, reset during partial progress, configurable one-/three-flick counts, three keyboard restart cycles, and two simulated energy spikes processed by the real parser.
- `git diff --check` passed. The changed scripts and actual scene were loaded by the tests; Bluetooth initialization was disabled in the test fixture as before.
- This revision has not been retested with a physical MUGIC device or visually in a running window. Multiplayer and exported platform builds remain untested.
- Hardware retest: open Movement Test Scene while holding neutral; verify a small accidental movement cannot immediately crack the egg; perform two deliberate flicks about 0.3–0.7 seconds apart; confirm one completion; reset and repeat. Also verify an isolated flick returns from `1/2` to `0/2` after 1.5 seconds.
- Tune **Object → Required Flicks** and **Flick Window Seconds** in Joy's scene Inspector. The defaults are provisional until confirmed with hardware. A higher required count needs a window long enough to accommodate the cooldown between flicks.

The entry below records the original implementation and its original test results; the two-flick behavior above supersedes its single-flick instructions.

## 2026-11-10 — Reusable movement and egg-cracking interaction

### Scope and documentation reviewed

- Read `AGENTS.md`, `README.md`, and `docs/MUGIC_IMPLEMENTATION_SPEC.md`. No `docs/CURRENT_TASK.md` was present.
- Inspected the actual connection scene, parser, movement scene, multiplayer code, project settings, and BLE extension setup.
- This entry covers the requested movement foundation and egg-cracking test only. It does not claim completion of the full M0 cooking milestone or M1 tutorial.

### Implementation

- Added `mugic-project/MugicMovement.gd`, a reusable `Node3D` base with parsed-motion input, optional orientation following, flick edge handling, configurable action cooldown, keyboard testing, enable/disable gating, and reset.
- Added `mugic-project/EggCrackingMovement.gd`. A recognized flick maps to `crack_egg`; its `crack_egg(data)` callback marks the egg cracked and emits `egg_cracked(data)` exactly once until reset.
- Attached the egg script to `Object` in `Joy's Testing.tscn`, preserving the existing cube, camera, light, and orientation preview. Froze the placeholder physics body so its collision shape does not fall away from the manually rotated mesh.
- Updated `MovementTest.gd` to forward motion to the object and display ready/cracked feedback. The cube changes from pale blue to yellow on completion. Added a Reset egg button and R shortcut.
- Space goes through the same `handle_action()` entry point as a device flick. The scene also runs directly without a Bluetooth device.
- Kept `ConnectionManager` and `MugicParser` unchanged. The connection manager remains alive as the parent of the movement test, and the existing `motion_updated` subscription forwards parsed data. Resetting the egg does not recreate the scene, reconnect BLE, or add signal subscriptions.

### Actual API and reuse

1. Attach `EggCrackingMovement.gd` to a `Node3D` or `MeshInstance3D` object. For an object that already has a script, use a child node and override movement targeting as needed.
2. Explicitly forward the existing parsed motion dictionary to `object.apply_motion(data)` from the containing scene, or connect the source's `motion_updated` signal to that method once. Attaching a script alone does not discover a global device or connect Bluetooth.
3. Connect `object.egg_cracked` to the station's animation/sound/gameplay callback. Input calls `handle_action(&"crack_egg", data)`, which invokes `crack_egg(data)` after input/cooldown checks.
4. Call `object.reset_movement()` to allow another egg. In Joy's scene, `reset_test()` also resets the visible feedback.
5. For another movement, extend `MugicMovement`, override `_apply_movement(data)` for continuous movement and/or `_perform_action(action, data)` for gesture behavior. Return true only for accepted actions; `action_triggered(action, data)` reports them.

The base currently targets 3D nodes. It is not a physics locomotion controller or a universal 2D/3D transform adapter. Disable `follow_orientation` when a gameplay object should remain still. Continuous orientation follows the existing parser's degree values: X = pitch, Y = yaw, Z = roll, with no second inversion or calibration.

The existing parser's boolean `flick` is the jolt event; there is no invented `jolt` field and no second raw acceleration detector. `flick_direction` is delayed and is not needed for nondirectional egg cracking. The parser already applies threshold, hysteresis, and cooldown; the base adds per-object action cooldown and rejects consecutive true flick packets. After startup/reset, device input must observe a non-flick packet before another flick, preventing a held/stale spike from cracking a new egg. Keyboard input is immediately available after reset.

Temporary defaults: Space for the semantic action, R for resetting this test, object cooldown 0.25 seconds. The unchanged parser uses energy threshold 60, re-arms below half that threshold, and applies a 250 ms cooldown. Energy is the absolute difference between squared acceleration magnitude and its calibrated baseline, not a value in degrees or a newly specified physical unit. Tune against hardware before changing these defaults. Only the active receiver should have keyboard input enabled when multiple objects share a scene.

### Validation

- Godot 4.7.2 headless editor import completed successfully with no script parse errors. The existing GDBLE extension reports that `BleDevice` cannot support hot reloading, so Godot disables extension reloading; this was not changed in this task. The initial sandboxed attempt could not save editor settings/logs; the permitted rerun completed.
- Added `mugic-project/tests/test_movement.gd`: **29 checks passed, 0 failures**. Coverage includes cooldown/recovery, unrelated actions, disabled/hidden/paused receivers, orientation forwarding, one completion per egg, visible text/color updates, repeated flick rejection, neutral rearming after reset, keyboard echo rejection, three consecutive keyboard complete/reset cycles, and no duplicate motion subscriptions.
- The integration test instantiates the real connection scene with an offline test subclass that skips only Bluetooth initialization. It exercises the existing scene-opening method and `motion_updated` route, including a synthetic acceleration spike processed by the real `MugicParser`. This verifies local integration, not BLE transport.
- During test development, fixed a test-script type-inference error and replaced a frame-timer wait with a wall-clock wait to match the cooldown's clock. The final suite above passed after those corrections.
- Ran `Joy's Testing.tscn` standalone through the Godot connector. Visually verified ready text/pale cube → Space → cracked text/yellow cube → R → ready text/pale cube. Runtime debug output and shutdown reported **no errors**. Stopped the test process afterward.
- `git diff --check` passed. Godot generated `.gd.uid` resource identifiers for the two new scripts and the test script.
- Physical MUGIC input, real BLE transition/reconnection, multiplayer, Windows, and exported macOS builds have not been tested for this change.

Repeat the automated check from the repository root (substitute your Godot executable if needed):

```sh
/Applications/Godot.app/Contents/MacOS/Godot --headless --path mugic-project --editor --import --quit
/Applications/Godot.app/Contents/MacOS/Godot --headless --path mugic-project --script res://tests/test_movement.gd
```

For manual keyboard testing, run `Joy's Testing.tscn` directly, or run the main scene and choose **Movement Test Scene** without connecting hardware. Press **Space** to crack and **R** or **Reset egg** to repeat. For a physical device, hold neutral before opening the scene so the existing calibration uses the intended pose.

### Next smallest step

Verify a real device: connect, hold neutral, open Movement Test Scene, jolt once, confirm one completion, reset, and repeat three times without reconnecting. Then connect `egg_cracked` to the next assigned cooking interaction. Full recipe/state/network systems remain outside this task.
