# Task 004: keyboard controls (WASD, Q/E, X)

## Goal
Give the regiment keyboard movement that works alongside the right-click march: WASD steps relative to facing, Shift+Q/E aims accumulating 22.5° turn steps, Q/E holds rotate smoothly, R taps an about-face, right-click hold aims the destination, X stops. Numbers and rules in GAME_MECHANICS.md, "Controls" (revised after playtests 1–2).

## Files
- `game/main.gd` — route key events to Battle commands.
- `game/sim/battle.gd`, `game/sim/regiment.gd` — new sim commands (no nodes).
- `game/view/battle_view.gd` — destination rectangle, target-facing marker, about-face pivot animation.
- `game/ui/hud.gd` — update the controls text (R is now about-face; Backspace restarts).
- `game/tests/test_sim.gd` — tests for the new commands.

## Rules
- W/S step forward and back along facing; A/D sidestep left/right. All relative to current facing.
- Holding a movement key keeps moving while held. A WASD step and a right-click march order coexist: issuing one cancels the other. Document whichever behaviour you pick.
- Q/E hold: rotate smoothly at the turn rate from `game/data/` — set it to 10°/s (playtest 2: 30°/s is still too fast).
- Shift+Q/E: aim 22.5° (180°/8) turn steps that ACCUMULATE — each press of Q or E while Shift is held adds or deducts 22.5° from the aimed target; the marker shows the accumulated target facing. The action executes only when Shift is released, then the regiment rotates toward the marker at the turn rate.
- R tap: about-face — 180° turn as a unique animation where the soldiers turn in place where they stand, after a slight delay (about 1 s). Sim: command with ~1 s wind-up, then facing reverses; view may animate the pivot.
- Backspace: restart (moved off R). Keep Space (fire) working.
- Right-click: press and hold shows a destination rectangle at the cursor with the formation's placement; moving the mouse aims it; releasing the mouse button executes the march.
- X stops: cancels any march order and halts.
- Sim stays node-free; every new command must be testable through Battle/Regiment. The view draws markers from sim/view state.
- New numbers go in `game/data/`, not hard-coded in sim.

## Done when
- New commands have sim tests and all existing tests still pass.
- The developer playtests: WASD moves, Shift+Q/E accumulates 22.5° steps that execute on Shift release, Q/E hold rotates smoothly at 10°/s, R about-face with delay, Backspace restarts, right-click hold-to-aim executes on release, X stops.

## Out of scope
Morale changes, formations, camera, new unit types.
