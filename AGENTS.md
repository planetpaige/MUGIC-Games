# MUGIC Games — Coding Agent Instructions

## Project location

- Git repository root: this folder.
- Godot project: `mugic-project/`.
- Inspect `mugic-project/project.godot` for the engine version,
  main scene, Autoloads, and input actions.
- Run Godot commands with `mugic-project/` as the project path.

## Read before implementation

1. Read `docs/MUGIC_IMPLEMENTATION_SPEC.md`.
2. Read `docs/CURRENT_TASK.md` when present.
3. Inspect existing scenes and scripts related to the task.

If the current task file is absent, follow the user's explicit task.
Do not implement the entire specification at once.

## Development rules

- Preserve and reuse the working MUGIC connection and data parser.
- Inspect existing APIs and signals before using them.
- Keep the prototype simple: primitive geometry and placeholder UI.
- Separate BLE input from gameplay rules.
- Support keyboard input for testing gameplay without hardware.
- Keep shared gameplay rules out of player-specific views.
- Avoid unrelated refactors, new frameworks, or unnecessary managers.
- Follow existing naming and folder conventions.

## Verification

- Run checks appropriate to the changed behavior.
- Check scene transitions and restart behavior when affected.
- Ensure restarting does not create duplicate signal connections.
- Keyboard or simulated-input tests do not prove BLE functionality.
- Report hardware, multiplayer, or platform checks that could not run.
- Do not claim a test passed unless it was actually performed.

## Completion report

Report:
- What behavior now works.
- Which files changed.
- What checks were performed and their results.
- Remaining limitations or unresolved decisions.
