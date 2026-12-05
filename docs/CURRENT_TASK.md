# Current task — local controller onboarding

Updated: 2026-12-05

## Assignment and ownership

The user requested revised implementation documentation and a calibration scene that also teaches movement after the device connects. They explicitly confirmed implementing the scene. A teammate is working on **multiplayer LAN connection setup**.

This increment implements local calibration/practice and the handoff to the existing kitchen movement prototype. Preserve the teammate's network manager, room discovery, host/join settings, lobby screens and RPC work. The current local completion signal is the future lobby integration point; no network readiness exchange is included.

## Implemented scope

- The tutorial is mounted under the connection scene’s existing `CanvasLayer` so it fills the viewport.
- `CalibrationTutorial.tscn` opens from the connection screen's **Controller setup & practice** button, or automatically when a device connects while that screen is visible.
- A stable resting pose requires 1.5 seconds of fresh orientation/acceleration readings and at least ten samples. Capture calls the existing parser calibration, then waits for a fresh reading without replacing the captured neutral with a tilted pose.
- Ten practice steps cover walking forward/back, stepping left/right, turning left/right, switching to Look mode, looking up/down and a one-flick egg exercise. They reuse gameplay input code.
- Live feedback, retry, skip-practice after calibration, recenter/restart, Back and keyboard practice are available. Device loss or a stream gap revokes readiness.
- Direction controls are available throughout device setup. Guided yaw and vertical look default to reversed based on player feedback; each is adjustable, and look pitch is independent of walking pitch.
- Continue opens the kitchen with the same reference and axis inversions. Guided input uses manual recentering; the diagnostic kitchen shortcut retains its original auto-recenter controls/default. Keyboard practice enters a keyboard-only kitchen.
- No BLE transport/parser changes, saved player profiles, recipe-state implementation, or LAN code changes are part of this task.

## Verification and remaining acceptance

Automated Godot 4.7.2 checks cover synthetic parser input, all lessons, stale/disconnected input, calibration handoff, keyboard-only routing and repeated scene cleanup. See `SPRINT_2_PROGRESS.md` for actual counts and environment caveats. A visible standalone preview was inspected and its first keyboard movement lesson completed.

Still required: physical MUGIC tuning and BLE continuity, full manual visual walkthrough, two-computer readiness/start integration, and exported Windows/macOS checks. Do not interpret simulated input or local scene tests as hardware/LAN validation.

The next smallest acceptance task is hardware-testing this flow. The full pantry-to-results recipe loop remains a separate future gameplay increment. Follow new user assignments rather than expanding this task into all remaining milestones.
