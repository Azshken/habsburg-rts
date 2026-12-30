# Task 011: recruits

## Goal
Close the strategy core loop ("take villages → raise regiments"): spend supplies at a held village to reinforce regiments. Supplies accumulate in task 010; this task spends them.

## Cossacks behaviour (reference — `docs/C2_MODDING_REFERENCE.md`)
- Men cost resources to raise (fusilier: 20 food + 5 iron per man).
- Villages are where workers and guards come from; regiments are raised from held ground.
- No barracks entity in this prototype (deferred) — recruitment happens at the village itself.

## Rules
- A regiment can reinforce at a village it owns when within capture radius (~20 m, same as 009) and not routed.
- Cost per soldier added: `recruit_cost_per_soldier` supplies in `data/` (untested starting value; reference fusilier ≈ 25 total resources per man).
- Reinforcing adds soldiers up to a cap per regiment (`recruit_max_soldiers`, starting 120 = one full squad; casualties can be replaced but not exceed the cap).
- Partial reinforcement allowed: spend what the stockpile allows, up to the cap; cost is charged per soldier actually added.
- Raising brand-new regiments is out of scope (needs a spawn point concept — later task).
- UI: with a regiment selected near an owned village, show a recruit hint/button (R is taken by about-face — pick a free key or a HUD button); HUD shows stockpile (from 010).
- Every sim rule gets a test: cost charging, cap enforcement, ownership/route gates, partial reinforcement.

## Files
- `game/sim/battle.gd` — recruit action (side, regiment, village).
- `game/data/` — recruit cost and cap (economy or unit stats).
- `game/ui/hud.gd` — recruit hint/button.
- `game/main.gd` — input wiring.
- `game/tests/test_sim.gd` — tests.

## Done when
- `godot --headless --path . --script res://game/tests/test_sim.gd` and `godot --headless --path . --script tests/test_march.gd` pass.
- Playtest happens later in a batch — the user plays 009–011 together.

## Out of scope
- New regiments / barracks, supply transport, upkeep, enemy recruiting (013 AI may reinforce later).