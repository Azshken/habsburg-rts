# Task 010: powder and supplies

## Goal
Villages give the two resources of the first version (GAME_MECHANICS "Villages and economy"): powder for shooting and supplies for recruiting. Firing consumes powder; with no powder a regiment cannot fire. Supplies accumulate now; spending them is task 011.

## Cossacks behaviour (reference — `docs/C2_MODDING_REFERENCE.md`)
- Villages produce coal, iron, gold or food; shots consume coal (fusilier: 5 coal per shot).
- Without powder troops cannot reload (GAME_MECHANICS, Shooting).
- Men cost food/iron to raise (fusilier: 20 food + 5 iron) — that is the supply cost in 011.

## Rules
- Per-side stockpiles: powder and supplies, held in the sim (battle level); starting amounts and rates in `data/`, untested starting values.
- Each village owned by a side produces powder and supplies per second (rates in `data/`; e.g. powder 0.5/s, supplies 1/s — pick values, state them, test them).
- Every volley that fires consumes `powder_per_volley` from the shooter's stockpile (reference: 5 coal per shot → 5). A side with less than that cannot fire: no hits, no reload started. Applies to player and enemy alike.
- Supplies only accumulate in this task (no spending yet). No stockpile cap for now — note it as a follow-up.
- HUD shows powder and supplies for both sides.
- Every sim rule gets a test.

## Files
- `game/data/economy.gd` (new) + `.tres` — rates, starting stockpiles, powder per volley.
- `game/sim/battle.gd` — stockpiles, production tick, powder gate on firing.
- `game/sim/regiment.gd` — only if `fire_volley` needs a "fired" signal; prefer gating in battle.
- `game/ui/hud.gd` — stockpile display.
- `game/tests/test_sim.gd` — tests.

## Done when
- `godot --headless --path . --script res://game/tests/test_sim.gd` and `godot --headless --path . --script tests/test_march.gd` pass.
- Playtest happens later in a batch — the user plays 009–011 together (workflow change 2026-12-30).

## Out of scope
- Spending supplies / recruits (011), village capture changes (009), enemy AI behaviour (013), stockpile caps and transport.