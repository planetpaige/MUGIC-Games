# Sprint #2 progress log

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
