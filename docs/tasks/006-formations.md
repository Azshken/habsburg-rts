# Task 006: formations (column, square) and stand-ground

## Goal
Regiments can be in line, column or square: column marches fast, square cannot move, changing formation takes 4 s. Stand-ground replaces "fortification": idle in line or square gives 25% less morale loss. Rules in GAME_MECHANICS.md "Formations" and "Stand ground".

## Files
- `game/sim/regiment.gd` — formation state, change timer, idle timer, stand-ground flag.
- `game/sim/battle.gd` — formation commands.
- `game/data/unit_stats.gd`, `game/data/line_infantry.tres` — change time 4 s, column march speed, stand-ground timers (60 s line, 5 s square), 25% reduction.
- `game/ui/hud.gd` — the keys and the current formation.
- `game/tests/test_sim.gd` — tests.

## Rules
- Changing formation takes 4 s. A regiment caught changing gets no formation bonus.
- Column: fast marching (speed multiplier from data/). Square: cannot move — march orders are ignored or halt it.
- Stand-ground: starts after 60 s idle in line and 5 s idle in square; while active it gives 25% less morale loss, applied wherever morale loss is computed (needs task 005). Moving or ordering resets the idle timer.
- Defense and melee bonuses are NOT in this task — they come with melee.
- Pick keys for line/column/square (e.g. 1/2/3) and show them in the HUD.

## Done when
- Tests cover: 4 s change time, no bonus while changing, square cannot move, stand-ground timers start correctly and cut morale loss 25%.
- All existing tests pass; the developer playtests formations and stand-ground.

## Out of scope
Defense/melee bonuses, cavalry, fatigue, camera.
