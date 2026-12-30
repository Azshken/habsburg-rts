# Task 009: villages

## Goal
The first piece of the strategy layer: villages on the field. A village is a capturable point with a neutral militia garrison. Capture it by clearing the militia and holding its centre for 10 s (GAME_MECHANICS "Villages and economy", first version). No peasants, no resource buildings, no powder/supplies yet (task 010).

## Cossacks behaviour (reference — `docs/C2_MODDING_REFERENCE.md`)
- A village is a main building linked to resource buildings; neutral villages keep a guard garrison (`COPMaxAmount` 30 men, 60 for a large village).
- Capture comes from defeating the militia. Our first version keeps it simple: clear the militia, then hold the centre 10 s.
- Placeholder art is fine: one sprite per village, guards drawn as soldiers with the existing rendering.

## Rules
- Scenario starts with 3 villages, all neutral, spread between the two armies.
- Village entity in `sim/`: position, owner (NEUTRAL / PLAYER / ENEMY), militia garrison, capture state (holding side, hold timer).
- Militia: a `Regiment` with its own stats in `data/` — about 30 soldiers, weaker than line infantry (starting values, untested).
- Capture radius ~20 m in `data/`. Capture requires: militia cleared (destroyed or routed) AND one side's regiment inside the radius. Timer counts down 10 s while the same side holds; if the holder leaves the radius the timer pauses; a different side entering resets it to that side. A recovered (no-longer-routed) militia inside the radius resets the timer.
- Owner change updates the village; the garrison does not respawn in this task.
- HUD shows the ownership count (neutral / player / enemy).
- Every sim rule gets a test.

## Files
- `game/sim/village.gd` (new), `game/sim/battle.gd` — village list, capture tick.
- `game/data/` — militia stats, village/capture values.
- `game/view/battle_view.gd` — draw villages and guards.
- `game/ui/hud.gd` — ownership count.
- `game/main.gd` — scenario setup (3 villages).
- `game/tests/test_sim.gd` — tests.

## Done when
- `godot --headless --path . --script res://game/tests/test_sim.gd` and `godot --headless --path . --script tests/test_march.gd` pass.
- Playtest: march to a village, fight the militia, hold the centre, capture it; HUD updates.

## Out of scope
- Peasants, resource buildings, powder/supplies (010), recruits (011), victory (012), enemy AI (013), camera.