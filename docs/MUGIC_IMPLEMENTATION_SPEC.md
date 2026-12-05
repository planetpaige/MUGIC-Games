# MUGIC Cooking Game — Coding Agent Implementation Specification

Updated: 2026-12-05

## 1. Purpose and source precedence

Use this document to implement the game incrementally. This is an implementation brief, not a README or a claim that the proposed files already exist.

Sources:

- **Game Design Document.pdf**: intended gameplay, roles, recipes, gestures, accessibility ideas, and design questions.
- **MUGIC_Prototype_Scene_Plan.xlsx**: simplified scene inventory, script ownership, and build stages dated 2026-11-05.
- **Sprint planning conversation**: proposed two-week, 5–10 total team-hour cooking interaction milestone. This is a planning assumption, not a confirmed capacity allocation.

The latest explicit user instruction controls scope. Use the simplified prototype architecture below instead of the earlier proposal for many separate managers. The GDD supplies the long-term design; features marked later or unresolved must not silently enter the current milestone.

**Current assignment: local calibration and movement onboarding, plus documentation reconciliation.** See `docs/CURRENT_TASK.md` for scope and verification. M0 remains the original minimum milestone; do not restart implemented features or implement later milestones wholesale. Preserve existing working code and adapt proposed names to repository conventions.

## 2. Current implementation and mandatory repository inspection

Repository inspection on 2026-12-05 found the following. “Implemented” describes local code and scene behavior, not physical-device, LAN, or exported-build acceptance.

| Area | Existing implementation | Remaining work |
| --- | --- | --- |
| Engine / entry point | Godot 4.7 project; installed checker 4.7.2. Main scene UID resolves to `scenes/TestConnectionManager.tscn`. No Autoloads are configured. | Integrate the final menu/session flow deliberately; `Main.tscn` is a separate LAN/menu development scene. |
| BLE and parser | `scripts/ConnectionManager.gd` owns the adapter and `MugicParser`; `motion_updated(data)` forwards degree-based pitch/yaw/roll, acceleration, energy and flick information. Child test scenes preserve that owner. | Retest real BLE through onboarding and gameplay transitions. Do not replace the working parser or transport. |
| Calibration / onboarding | `CalibrationTutorial.tscn` checks live data and a steady resting pose, teaches ten basic input steps, supports repeat/skip/recenter and keyboard practice, and hands local settings into the kitchen. Opens on device connection or the setup button. | Hardware tuning and later LAN readiness integration; no saved player profile or tutorial-history persistence. |
| Kitchen movement | `Kitchen.tscn`, `KitchenPlayer.gd`, and `MugicPlayerInput.gd`: 3D walking/collision, yaw turning, separate Look mode, axis inversion, stale-input stop, recenter and reset. WASD/arrows provide keyboard testing. | Ingredient/station gameplay and final navigation design. Existing free movement is a prototype, not proof of a complete recipe loop. |
| Egg cracking | Reusable `EggCrackingMovement.gd` with sequence window, cooldown, neutral rearming and one completion per reset. Standalone egg scene and Joy's test exist. | Integrate with ingredient state and the recipe. Scripts default to two flicks; current egg/test scenes and onboarding use one. |
| Mixing | `MixingMovement.gd` counts alternating yaw/roll strokes with wrap handling; scene progress and restart exist. | Recipe integration and hardware mapping decision. Current Joy's scene uses yaw; yaw versus roll remains configurable. |
| Timing / flipping | `Timing.gd` and `FlippingMovement.gd`: pitch-stroke or Space input, moving target window, success/miss feedback, pancake animation and restart. | Connect outcomes to recipe progression and attempts; the standalone prototype is not a full pancake recipe. |
| Kitchen assets | Existing kitchen layout and reusable imported prop scenes. | Reuse these assets; new onboarding UI remains simple. |
| LAN / lobby | `NetworkManager.gd`, `main.gd`, host/join/waiting-room screens contain ENet and UDP discovery/room-code work. | **Teammate-owned LAN connection setup is in progress.** This task does not change transport, discovery, room UI or RPC ownership, or claim multiplayer gameplay is complete. |
| Recipe session | Proposed shared recipe/controller architecture below. | Pantry → fetch → carry/place → crack → cook → results/replay is not yet integrated. |

Before editing:

1. Read repository instructions and inspect `project.godot` for the actual Godot version, main scene, Autoloads, and input actions.
2. Locate the existing Bluetooth adapter, `MugicParser`, connection UI, multiplayer code, and test scenes.
3. Trace their signal names, payload shapes, lifecycle, and platform dependencies. Do not invent parser fields, BLE APIs, UUIDs, orientation units, or networking methods.
4. Identify whether BLE already survives scene transitions. Preserve it if it does; refactor only if necessary.
5. Map existing files to the responsibilities in this document. Prefer small changes over replacing a working subsystem.
6. Record what was actually runnable and tested. Hardware checks require a real device; keyboard tests do not prove BLE functionality.

The architecture and inventory below describe the target design. The table above records the actual implementation; proposed component names do not require new managers, renames or Autoloads.

## 3. Product intent

A desktop-first cooking game in Godot/GDScript, targeting Windows and macOS. The intended presentation is first-person, with fixed views at kitchen stations and a 3D or 2.5D kitchen. MUGIC motion controls navigation and cooking interactions.

Player flow: connect device → local calibration → optional movement practice → kitchen. Keyboard practice bypasses sensor calibration explicitly. In the future multiplayer flow, local setup returns to lobby readiness; it must not independently start the shared game.

Two gameplay interaction contexts, following the separate setup context:

- **Navigation:** choose a station, collect ingredients, transport them, and place them at a station.
- **Minigame:** lock the relevant station view and interpret motion as the current cooking action.

Single-player combines navigation and cooking responsibilities. Multiplayer divides them between Scout and Chef. The working multiplayer assumption is two computers, each with its own MUGIC device and a different local view of one shared session. Split-screen is not part of this prototype.

Future web/mobile support is a design aspiration, not a prototype compatibility requirement. Do not assume the current BLE implementation works on those platforms.

## 4. Milestones and scope boundaries

### M0 — Immediate sprint: one cooking interaction

Goal: connect MUGIC or select keyboard testing, open a placeholder cooking scene, perform one action, see completion, and restart without reconnecting.

Required:

- Reuse the existing device connection and parser.
- Keep the BLE service alive when moving from menu to gameplay.
- One placeholder stove, camera, light, and simple start control.
- One recognized gesture with configurable threshold and cooldown.
- Equivalent keyboard input through the same action handler.
- Idle → active → completed flow, visible progress, and restart.
- A completion signal emitted exactly once per run.

For this small milestone, a gesture filling a progress bar is acceptable as a **temporary input-validation mechanic**. It does not settle the final cooking rules. Name it `CookingMinigame` if it uses progress; reserve `TimingMinigame` for actual timing-window behavior. Temporary logic may live in the gameplay script at the five-hour capacity level, with the extraction noted explicitly.

Exclude ingredient inventory, full recipe sequencing, multiple stations, role-specific scenes, scoring, art, polished UI, and complete multiplayer synchronization from M0.

### M1 — Complete single-player tutorial prototype

Goal: menu → connect/choose keyboard → calibration and optional movement practice → pantry → collect egg → stove → place/crack egg → timing-based cooking → completion/results → replay.

Add reusable station and ingredient scenes, recipe state, a simple timer/score display, pause/disconnection handling, and the final tutorial cooking interaction. Use one shared kitchen with pantry, stove, and trash instances.

### Local onboarding — current increment before the recipe loop

- Use `CalibrationTutorial.tscn` under the existing connection owner; do not open another Bluetooth adapter.
- Require fresh finite orientation and acceleration samples. Capture neutral after a stable 1.5-second hold and at least ten samples; movement or a packet gap restarts the hold.
- Teach forward/back, left/right, turning, Walk/Look switching, looking up/down, and one egg-cracking flick. Teach mixing/flipping and other recipe-specific gestures at their activities later.
- Use the same `MugicPlayerInput` and `EggCrackingMovement` as gameplay. Require neutral between steps, and never let setup actions advance recipe state.
- Allow repeat, recalibrate, Back and skip-practice after calibration. Keyboard practice is available without a device and must not report calibrated hardware.
- Guided setup defaults to reversed yaw and reversed vertical look following player hardware feedback. Expose clear direction toggles throughout device setup and in the kitchen. Vertical-look pitch and forward/back walking pitch have independent preferences; keyboard controls retain their normal directions. Defaults still need physical-device retesting for different grips.
- Preserve neutral and axis inversions on the kitchen handoff, start in Walk mode, and wait for neutral before accepting movement. Guided setup disables automatic recentering; the existing diagnostic kitchen shortcut retains its adjustable three-second default.
- No score or countdown runs during setup. Suggested onboarding duration is 30–60 seconds, not a timeout or validated usability result.
- Calibration is local and session-only. Device loss revokes setup readiness; returned data must be calibrated again. Calibration does not imply LAN connectivity or remote readiness.

### M2 — Shared multiplayer tutorial

Integrate existing host/join work. Add lobby readiness and distinct Scout/Chef roles. Both computers load the same session structure, each with one local role view. The host owns shared gameplay state.

The optional M0 networking spike only demonstrates that one action can be transmitted and reflected on both computers. It is not acceptance of M2.

### M3 — Additional recipes and mechanics

Add pancakes, sushi, progress/repetition/balance minigames, floor threats, and expanded settings only after the tutorial works. Prioritize additions individually; do not implement the entire backlog at once.

## 5. Minimal architecture and ownership

| Component | Location / lifetime | Owns | Must not own |
| --- | --- | --- | --- |
| `main.gd` | Main scene / app lifetime | Screen transitions and simple UI routing | Recipe progress or cooking rules |
| Existing `ConnectionManager` / parser | Persistent parent of local screens | Device connection, existing adapter/parser, connection events | Game rules or scene-specific HUD references |
| Existing `NetworkManager` | Child of `Main.tscn`; teammate-owned | Host/join, peers, action/state transport | Independent copies of recipe/scoring rules |
| `CalibrationTutorial.gd` | Local setup screen | Calibration prompts, practice feedback and local completion profile | BLE transport, LAN start, recipe outcomes |
| Existing input scripts; future `InputRouter.gd` if needed | Active local context | Motion/keyboard mapping, input context, gesture cooldown | BLE transport or authoritative outcomes |
| `SessionController.gd` | GameSession | Recipe progress, ingredients, station, timer, score, pause reasons, active activities | Menu presentation |
| `Station.gd` | Each station | Allowed interactions and local presentation | A second authoritative inventory |
| `Ingredient.gd` | Each ingredient visual | ID/state presentation | Authoritative item ownership |
| `PlayerView.gd` | Selected local view | Camera configuration and role-specific HUD | Shared game rules |
| `HUD.gd` | Local view | Display state and emit UI requests | Direct mutation of score/recipe state |
| Minigame script | Active activity | Mechanic progress and one result | Recipe advancement or final total score |

For the target prototype, `main.gd` combines the proposed GameManager/UIManager responsibilities. `SessionController.gd` combines level, recipe, scoring, and pause coordination. Do not create separate managers merely to match the original naming list.

Use signals for reporting events and explicit references for coordination. Avoid brittle absolute paths to another scene's private children. Keep static recipe/configuration data separate from mutable session progress.

## 6. Scene inventory

The workbook's first-loop group represents M1, not a requirement to build all ten scenes during M0.

| Scene | Root | Minimum contents | Stage |
| --- | --- | --- | --- |
| `Main.tscn` | Node | ScreenContainer, optional app CanvasLayer | M0 |
| `TestConnectionManager.tscn` | Node2D | Current entry point, existing adapter/parser and local test routing | Existing; preserve lifetime |
| `CalibrationTutorial.tscn` | Control | Stable-hold calibration, movement lessons, live feedback and keyboard option | Current local increment |
| `MainMenu.tscn` | Control | Device name/connect/status, keyboard test mode, start/mode buttons | M0, expanded in M2 |
| `GameSession.tscn` | Node | SessionController, InputRouter, kitchen/world content, PlayerViewSlot | M0 |
| `Kitchen.tscn` | Node3D | Light, floor, station instances | M1; may be inline in M0 |
| `Station.tscn` | Node3D | Primitive mesh, camera Marker3D, ingredient slots, MinigameMount | M1 |
| `Ingredient.tscn` | Node3D | Colored primitive, Label3D, ingredient ID/state | M1 |
| `SinglePlayerView.tscn` | Node3D | Camera3D and HUD instance | M1; may be inline in M0 |
| `HUD.tscn` | CanvasLayer | Recipe/timer/score labels, progress, motion hint, pause/results panels | M1; minimal controls in M0 |
| `TimingMinigame.tscn` | Node3D | Timing mechanic, placeholder prop, feedback signals | M1; M0 may use temporary CookingMinigame |
| `Lobby.tscn` | Control | Existing host/join controls, roles, ready/start | M2 |
| `ScoutView.tscn` | Node3D | Lower/obscured camera, HUD with recipe | M2 |
| `ChefView.tscn` | Node3D | Counter-height camera, HUD without recipe | M2 |
| `ProgressMinigame.tscn` | Node3D | Configurable accumulated-motion progress | M3 |
| `RepetitionMinigame.tscn` | Node3D | Counted gestures with cooldown | M3 |
| `BalanceMinigame.tscn` | Node3D | Balance zone and continuous-outside timer | M3 |
| `FloorThreat.tscn` | Node3D | Primitive threat, approach/deadline behavior | M3 |

The target menu will expose the existing connection UI; currently it lives in `TestConnectionManager.tscn`. Onboarding is a child screen under that owner. Pause, reconnect notice, and results belong in HUD when the full session is integrated. Use the existing connection scene as a reusable child if that avoids unnecessary rework. Settings can remain a small dictionary or exported tuning values initially.

### Shared scene composition

```mermaid
flowchart TD
    Main["Main"] --> Screen["ScreenContainer"]
    Screen --> Menu["Menu or lobby"]
    Screen --> Setup["Local calibration and practice"]
    Setup --> Ready["Local ready result"]
    Screen --> Session["GameSession"]
    Session --> Controller["SessionController"]
    Session --> Input["InputRouter"]
    Session --> Kitchen["Kitchen"]
    Session --> View["One local player view"]
    Kitchen --> Stations["Station instances"]
    View --> HUD["HUD instance"]
```

Menu/lobby and GameSession are alternatives in ScreenContainer. Instantiate one local player view: single-player, Scout, or Chef. Both multiplayer peers use the common gameplay shell; do not maintain two independent games by duplicating the scene rules.

Prefer grouping scripts beside their scene files under `scenes/app`, `scenes/gameplay`, `scenes/players`, `scenes/minigames`, and `scenes/ui`, with persistent services under `services` and recipe definitions under `data/recipes`. Follow existing repository layout when equivalent.

## 7. State and action contracts

These are proposed contracts. Adapt names/types to the existing project, then document the actual contract in code.

### Actions

Input produces semantic actions such as `navigate_station`, `pick_up`, `place_item`, `crack_egg`, `cook_action`, and `pause_request`. The minigame must not subscribe directly to raw BLE packets.

Keep separate input contexts: MENU, CALIBRATION/PRACTICE, NAVIGATION, MINIGAME, and PAUSED. A gesture must not both switch stations and perform a cooking action. Clear cooldown/gesture history appropriately when restarting or recalibrating to avoid stale input triggering the next task.

Use the existing parser's actual units and coordinate conventions. Thresholds, dead zones, handedness/inversion, and cooldowns should be configurable rather than scattered magic numbers. Only implement the settings UI required for the assigned milestone.

### Session state

M0 needs activity phase and progress. Expand in M1/M2 to include:

- Mode, recipe ID, current step, current station.
- Player/role assignment and held item IDs.
- Ingredient IDs, processing states, and station slot contents.
- Elapsed gameplay time, score inputs, pause reasons.
- Active activity IDs, owners, progress, remaining attempts, and terminal result.

Keep runtime state in the session, not in shared `.tres` recipe definitions. Use stable IDs in network payloads rather than object references or local instance IDs.

### Minigame interface

```text
start(config, activity_id)
handle_action(action)
cancel()

progress_changed(activity_id, progress)
finished(activity_id, result)
```

The exact GDScript types are implementation choices. Define `result` explicitly, including success/failure/cancelled and relevant attempt/bonus information. Completion is terminal and emitted once. Ignore stale actions after completion or cancellation.

SessionController decides recipe advancement, retries, ingredient consumption, and scoring. Restart resets the activity, disconnects obsolete signal subscriptions, and prevents duplicate input handlers.

Later Scout balancing and Chef cooking may run concurrently. Expand active activities by ID/owner; do not make a single global `current_minigame` a permanent architectural constraint.

## 8. Gameplay requirements retained from the GDD

This section preserves the design backlog. It does not expand the assigned milestone.

### Player roles

| Role | Intended responsibilities | Information / view |
| --- | --- | --- |
| Single-player | Navigate, collect/transport items, cook | Recipe visible; all required actions |
| Scout | Navigate stations, select/carry/place ingredients; later balance and kick threats | Recipe visible; lower/partly obscured view |
| Chef | Perform cooking actions when ingredients are present | Counter view; recipe hidden; communicates with Scout |

Navigation generally cannot interrupt a minigame. Processed ingredients remain at their station for later use or collection. Wrong ingredients must be discarded before proceeding; the GDD's simplified trash accepts wrong ingredients only. Define correctness relative to the current recipe step when implementing inventory.

### Stations

Pantry, stove, countertop/cutting board/mixing area, sink, rice cooker, floor activity area, and trash. M1 uses only pantry, stove, and trash. Add other station types as configured instances of the reusable station where practical.

### Recipe progression

| Recipe | Intended steps | Ingredient/state examples |
| --- | --- | --- |
| Tutorial: scrambled egg | Fetch egg, transfer, crack into pan, cook | Whole egg → cracked/raw egg → cooked scrambled egg |
| Pancakes | Fetch dry/wet ingredients, mix, transfer batter to pan, cook/flip, finish | Dry mix, milk, salt, butter, egg, syrup; unmixed/mixed batter; raw/cooked pancake |
| Sushi | Wash/cook rice, season rice, prepare fillings, arrange on seaweed, roll, slice | Rice, seaweed, vinegar, cucumber, avocado, shrimp/salmon, soy sauce, wasabi |

Exact ingredient grouping, dependencies, quantities, and recipe step order must be represented as explicit data when implemented. The GDD groups flour/sugar/baking powder to reduce fetching and contains some unfinished step details; do not invent a production recipe from culinary assumptions.

### Minigames and interactions

| Mechanic | Intended input | Outcome / rule | Stage |
| --- | --- | --- | --- |
| Mix | Yaw left/right; one recipe section instead says roll | Fill progress, cannot fail; mapping unresolved | M3 |
| Flip pancake | Upward pitch/swipe | Timing window; failure consumes an attempt; optional gold bonus unresolved | M3 |
| Cook | Timing input | Slower timing task, one interaction; tutorial implementation | M1 |
| Cut | Repeated pitch up/down | Complete configured number of cuts; cannot fail | M3 |
| Transfer cut food | Yaw swipe | Move cut ingredients into container; cannot fail | M3 |
| Arrange sushi | Repeated jolts | Add ingredients one by one, with cooldown/animation gating | M3 |
| Roll sushi | Roll | Fill progress; cannot fail | M3 |
| Wash rice | Yaw, then pitch to pour | Wash progress, then drain water | M3 |
| Cook rice | Jolt to insert, then timing action | Insert cannot fail; timing may fail | M3 |
| Balance | Roll | Stay in green; proposed failure after 3 continuous seconds in red | M3; failure behavior unresolved |
| Kick floor threat | Yaw | GDD proposes 1-second response window and shared activity failure if missed | M3 |
| Pantry browsing | Roll + jolt or pitch | Browse, choose, carry and place items; correct ingredient can have audiovisual cue | M1 subset; exact mapping unresolved |
| Crack egg | Jolt | Simple station interaction, not a separate minigame | M1 |

For pancakes, one successful pancake completes the relevant requirement. The draft proposes X attempts per bowl, then remixing when attempts run out, with penalties for failed attempts. X and the penalty are not specified.

### Timer, score, failure and tutorial feedback

- GDD score concept: start with a maximum time-derived score that decreases as gameplay time passes, clamp at zero, add bonuses, and map to manually configured star thresholds.
- Exact initial score, decay rate, bonuses, penalties and thresholds are unresolved. Keep values configurable and clearly label any temporary tuning defaults. M0 needs no scoring.
- A hard recipe time limit is a possible difficulty option, not a settled default.
- A failed minigame may retry or consume attempts. Do not assume every failure ends the entire session.
- Onboarding uses text instructions, a live movement marker, progress and immediate success feedback. It runs before gameplay scoring. Introduce recipe-specific movements at the relevant activity with a persistent hint afterward; future timed recipe demonstrations should pause the recipe clock. Remembering demonstrations per save remains deferred.
- Future accessibility ideas include sensitivity/dead-zone tuning, jolt cooldown, gesture inversion/rebinding, handedness, tooltips/narration and high contrast. Implement individually when requested.

## 9. Multiplayer and pause requirements

**Ownership: a teammate is implementing multiplayer LAN connection setup.** Preserve their `NetworkManager.gd`, `main.gd`, `LobbyConnectScreen`, `JoinRoomScreen`, and `WaitingRoom` work. The current code already includes room codes and UDP discovery with ENet; reuse it when integrating. Do not add a second LAN path or make unrelated changes to the older connection screen's host/join prototype.

Local onboarding integration contract:

- Parent forwards the existing `motion_updated(data)` signal to `CalibrationTutorial.apply_motion(data)` once, sets `parser_resets_reference = true`, and handles `calibration_requested` synchronously with `MugicParser.calibrate()`. That flag declares the callback resets the parser frame to zero; standalone users leave it false to use the captured local angle reference.
- `completed(profile)` fires once after explicit Continue. The dictionary contains `keyboard_mode`, `calibrated`, local `neutral: Vector3`, dead zone/full-speed values, `invert_pitch` (walking), `invert_look_pitch` (looking), roll/yaw inversions and auto-recenter interval. It is local configuration, not a network payload. Current wiring opens the local kitchen.
- The teammate's future lobby integration should consume completion as **local input readiness**, then return to the lobby. It should publish only the needed readiness/input-mode state using the existing network layer. A keyboard test must never appear as a calibrated MUGIC.
- `back_requested` cancels setup; `clear_motion()` invalidates device calibration on disconnect. Unsubscribe when replacing/freeing the screen. Clear the future lobby's readiness on cancellation, device loss or changing input source.
- LAN-connected, input-ready and role-selected are separate conditions. The host starts only after both players meet the required conditions. Local setup does not need to wait for the teammate's transport work to be testable.

This readiness exchange and two-computer start gate are **not implemented by the local onboarding increment**.

M2 requirements:

1. Host selects recipe/level and starts only when connected players are ready and have distinct roles.
2. Each peer uses its own local input device. Guest sends semantic action requests to a shared stable network endpoint.
3. Host identifies the actual sender and validates assigned role, activity, station, ingredients and action eligibility.
4. Host owns recipe progression, score, timer, item ownership and final minigame outcomes. Clients render updates; they do not independently commit outcomes.
5. Keep network endpoints in common nodes such as NetworkManager, not only inside role-specific scenes. Use explicit activity IDs to reject delayed actions from previous runs.
6. Initially favor correctness and simple state updates. Do not add prediction, host migration, or complex replication frameworks without a demonstrated need.

Pause is shared gameplay state. Manual pause and device disconnection are separate reasons; clearing one reason must not clear another. The GDD requires only the initiating player to release their manual pause. A disconnected device blocks gameplay until recovered or the session is exited.

Network processing, BLE status/reconnection, and pause UI must remain responsive while gameplay is paused. Multiplayer pause must be communicated explicitly to the other peer. Peer loss should show a clear message and allow exit; seamless network reconnection is not part of the initial commitment.

Use Escape for prototype pause. The GDD's shake-to-pause gesture and compensation for time spent shaking are deferred because they may conflict with jolt-based cooking and require tuning.

## 10. Current priorities and original sprint estimate

| Priority | Next deliverable | Ownership / scope |
| --- | --- | --- |
| 1 | Hardware-check calibration, movement directions, flick comfort and setup-to-kitchen continuity | Local onboarding; synthetic tests do not prove BLE |
| 2 | Finish LAN create/join/discovery and connection settings | Teammate; coordinate before touching their implementation |
| 3 | Connect local input readiness to lobby state and the host start gate | Joint integration after LAN interfaces are stable |
| 4 | Complete the single-player ingredient/recipe loop using existing interactions | Future assigned gameplay increment |

### Original M0 planning estimate

The following is the historical 2026-11-10 plan, not a fresh estimate or a list of wholly unimplemented features.

Capacity assumption: 5–10 total team hours. Estimates are planning allowances, not guarantees; inspect the repository before committing.

| Task | Acceptance | Estimate |
| --- | --- | ---: |
| Preserve BLE across transition | Gameplay still receives parsed data after leaving connection UI | 1 h |
| Basic gameplay scene | Camera, light, stove placeholder, Start control | 1 h |
| One semantic action | MUGIC gesture and keyboard action share handler; cooldown prevents accidental repeats | 1.5 h |
| One reusable cooking test | Start, visible progress, completion signal | 2 h |
| Session flow | Idle → cooking → completed; restart without reconnecting | 1 h |
| Integration and verification | Repeat loop three times; test keyboard and available hardware; fix blockers | 1.5 h |
| **Core M0 total** | | **8 h** |

- At 5 hours: use inline gameplay logic and basic labels; preserve some integration-test time. Defer scene extraction.
- At 8 hours: complete the core M0 loop.
- At 10 hours: optionally spend 2 hours investigating action/progress transmission over the existing multiplayer connection. Report remaining gaps; do not claim full multiplayer delivery.
- Suggested sequence: week 1 covers persistence, scene and input; week 2 covers minigame, restart and integration.

## 11. Acceptance checklist

### M0

- [ ] Existing connection code remains functional.
- [ ] Connection survives menu-to-gameplay transition.
- [ ] Keyboard mode can run the loop without hardware.
- [ ] One intended gesture produces the expected action and visible feedback.
- [ ] Completion fires once; late input cannot continue a finished run.
- [ ] Restart resets state and does not accumulate duplicate signal handlers.
- [ ] Three consecutive start/complete/restart cycles succeed.
- [ ] Actual hardware tests and unavailable tests are distinguished in the handoff.

### Local calibration and onboarding

- [x] Fresh synthetic parser data and a stable hold are required before device practice.
- [x] All ten input lessons pass with simulated device input; keyboard practice completes three full runs.
- [x] Skip affects practice only; keyboard completion never claims device calibration.
- [x] Recenter/data loss clear setup progress; disconnect before deferred Continue cancels the handoff.
- [x] Calibration and inversions transfer into the kitchen; held tilt waits for neutral.
- [x] Repeated setup/kitchen/back transitions retain exactly one active motion receiver.
- [ ] Physical MUGIC calibration/directions/comfort and live BLE scene transitions are verified.
- [ ] Two computers exchange local readiness and gate the shared start (teammate integration).

These checked items reflect automated local tests, not hardware or multiplayer acceptance. See `SPRINT_2_PROGRESS.md` for results and limits.

### M1 additions

- [ ] Pantry → egg → stove → crack → cook → results works end to end.
- [ ] Wrong station/item interactions do not advance the recipe or duplicate items.
- [ ] Timing success/failure boundaries behave consistently; retries reset correctly.
- [ ] Navigation is blocked during the cooking interaction.
- [ ] Pause freezes gameplay progress and timer while UI/device status remains responsive.
- [ ] Device loss produces a clear pause/reconnection state.
- [ ] Replay resets runtime state without mutating the static recipe definition.

### M2 additions

- [ ] Host and guest connect; incompatible role selection prevents start.
- [ ] Each computer loads the correct local view and recipe visibility.
- [ ] Scout actions affect the same shared station/items seen by Chef.
- [ ] Chef cooking advances the shared recipe exactly once.
- [ ] Wrong-role, stale, or invalid actions are rejected by the host.
- [ ] Both peers agree on progress and final outcome.
- [ ] Shared pause, device loss and peer loss have clear behavior.

Use small logic tests for gesture cooldown, timing boundaries, recipe transitions and duplicate completion when those systems exist. Pair them with manual scene/device tests. Do not build a large testing framework solely for placeholder UI.

## 12. Open decisions and safe prototype defaults

| Question | Prototype handling until explicitly decided |
| --- | --- |
| Mixing uses yaw or roll? | Do not hardcode a global mapping. Keep per-action configuration; M0's gesture is only a test choice. |
| Exact motion units and orientation? | Inspect the existing parser and verify with hardware before tuning. |
| Final timing and score parameters? | Expose temporary tuning values; record them as defaults rather than approved design. |
| Room code or address-based join? | Reuse the implemented join mechanism. |
| Full 3D movement or station switches? | Preserve and teach the existing free-movement kitchen prototype. Final station navigation is still a design decision; do not remove working locomotion to match the earlier fixed-view proposal. |
| Motion pause conflicts with jolts? | Use Escape; defer motion pause. |
| Balance failure and floor-threat coupling? | Keep deferred until the team confirms the shared-failure rules. |
| Do demonstrations consume time? | Setup has no gameplay timer. Future recipe demonstrations should pause the recipe clock. |
| Automatic recentering? | Guided setup/kitchen uses explicit recentering; diagnostic shortcut retains the existing configurable interval. No automatic sensitivity learning yet. |
| Remember calibration across sessions? | Session-only; recalibrate after reconnect. Saved preferences/tutorial history are deferred. |
| Who controls placement/cracking in multiplayer? | Follow Scout transport / Chef cooking split; confirm ambiguous actions before M2 integration. |
| Mac BLE export configuration? | Inspect existing plugin/export setup and test an exported build; do not assume an editor-only fix covers distribution. |

Ask about decisions only when they block the assigned milestone or materially change the experience. Use configurable, documented temporary values for routine tuning. Do not convert brainstorming questions in the GDD into hidden requirements.

## 13. Coding-agent handoff requirements

For each completed task, report:

1. What player-visible behavior now works.
2. Files changed and how they map to this specification.
3. Tests/checks actually performed and their results.
4. Hardware, platform or networking checks not performed.
5. Temporary defaults, unresolved design questions, and the next smallest task.

Do not mark a task complete just because a scene or script file exists. Acceptance is working behavior. Do not claim multiplayer, BLE, or macOS export validation without running the corresponding checks.
