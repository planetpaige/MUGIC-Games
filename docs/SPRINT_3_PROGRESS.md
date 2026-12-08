# Sprint #3 progress log

Updated December 7, 2026. This log covers the workspace changes after `9e2ec10`, the last commit recorded in the [Sprint 2 progress log](SPRINT_2_PROGRESS.md). The updates below were in the working tree when this entry was written.

## 2026-12-07 — Downward jolt for egg cracking

After calibrating, keep the controller in your resting grip and give it one quick downward jolt. The controller practice exercise, standalone egg scene, and Joy’s movement test each require one accepted jolt. **Space** remains the keyboard equivalent. **R** or the reset button restarts either test scene.

The parser includes the acceleration captured during calibration as `rest_acc` when it emits a `flick` packet. The egg receiver subtracts that reference from the current acceleration and checks whether the result falls within **45° of straight down**. The angle is adjustable in the Inspector via **Downward Cone Degrees**. The calculation assumes the player keeps roughly the same grip after calibration. A flick needs a valid resting reference to count.

The shared flick threshold and cooldown retain their existing settings. The reusable egg receiver still defaults to two accepted jolts within 1.5 seconds. It counts each accepted jolt once, clears partial progress when the window expires, and emits one completion per egg.

### Files updated

- [MugicParser.gd](../mugic-project/scripts/MugicParser.gd) captures and forwards the resting acceleration. [EggCrackingMovement.gd](../mugic-project/scripts/Mini%20Games/EggCrackingMovement.gd) applies the direction check to egg cracking.
- [CalibrationTutorial.gd](../mugic-project/scripts/CalibrationTutorial.gd), [EggCracking.tscn](../mugic-project/scenes/mini%20games/EggCracking.tscn), and [Joy’s Testing.tscn](../mugic-project/scenes/Joy%27s%20Testing.tscn) teach the downward jolt. Joy’s progress label now reads **Jolts**.
- [test_movement.gd](../mugic-project/tests/test_movement.gd) covers a downward jolt from a tilted resting grip, sideways and upward jolts, mostly sideways jolts with a downward component, missing calibration data, and the two-jolt sequence. [test_calibration_tutorial.gd](../mugic-project/tests/test_calibration_tutorial.gd) uses a simulated downward jolt to complete the practice lesson.

## Startup scene serialization

The working-tree edit to [TestConnectionManager.tscn](../mugic-project/scenes/TestConnectionManager.tscn) adds a node ID to the **Controller setup & practice** button and reorders its saved properties and signal connection. The button still opens the same calibration tutorial.

## Verification

Godot 4.7.2 ran all four suites headlessly on December 7. All **404 checks passed** with zero failures.

| Suite | Checks passed | Coverage |
| --- | ---: | --- |
| Movement | 141 | Direction filtering, sequence and cooldown behavior, keyboard input, crack animation, reset, and signal routing |
| Calibration tutorial | 138 | Simulated downward jolt in the egg lesson, keyboard practice, and handoff to the kitchen |
| Kitchen movement | 78 | Walking, looking, calibration, and scene lifecycle |
| Timing | 47 | Pancake flipping and timing-window regression, run at a fixed 60 FPS |

The suites used simulated sensor data and keyboard input. Godot reported the existing macOS system-certificate lookup diagnostic and returned exit code 0 for all four suites.

## Remaining verification and integration

- Test with a physical MUGIC. Calibrate in a comfortable grip, verify that downward jolts count while upward and sideways motions leave the egg intact, then reset and repeat without reconnecting. Confirm that the 45° tolerance and existing jolt threshold feel comfortable.
- Verify live BLE through setup, scene transitions, disconnect, and reconnect. Two-computer LAN readiness and exported macOS and Windows builds still need separate checks.
- The pantry-to-results recipe loop remains pending. The current egg gesture is available in the local practice and test scenes.
