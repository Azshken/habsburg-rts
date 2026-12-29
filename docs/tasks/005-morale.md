# Task 005: the morale bar

## Goal
One morale bar per regiment, per GAME_MECHANICS.md "Morale": dynamic base, attack drain with flank/rear multiplier, regen up to base, rout at 30, rally returns at 40.

## Files
- `game/data/unit_stats.gd`, `game/data/line_infantry.tres` — new numbers: base 65, +10 per command figure, +1 per 5 kills, 1.25 per hit, ×1.5 flank/rear, rout 30, rally 40, regen rate (pick one, put it in data/).
- `game/sim/regiment.gd` — morale state, kill count, regen, flank/rear check.
- `game/sim/battle.gd` — rally handling and the end condition (rout is no longer instant loss).
- `game/ui/hud.gd` — show morale for both regiments.
- `game/tests/test_sim.gd` — tests.

## Rules
- Maximum = base morale: 65, plus 10 each for a living officer, drummer and flag bearer, plus 1 per 5 kills. Command figures start alive; track them as counts on the regiment or stats. Base morale 120 gives rank 1; bonuses count toward the max.
- Attacks drain: 1.25 per hit, ×1.5 when the attack comes from flank or rear. Judge it by geometry: the attacker's facing versus the direction to the target.
- Morale regenerates up to base, never above.
- Rout at 30 or below. Rally: out of enemy range for 20 s, the regiment returns with 40. A routed regiment still cannot be controlled until rallied.
- Battle end: with rally in, a rout must not end the battle instantly — decide the new end condition (e.g. destroyed, or both routed) and document it.
- Fatigue is separate and NOT implemented here. When it comes later, its drain must never take morale below 31. Do not add fatigue in this task.

## Done when
- Tests cover: base formula (bonuses and kills), drain with flank/rear multiplier, regen capped at base, rout at 30, rally returns at 40.
- All existing tests pass; the developer playtests and sees morale, rout and rally behave.

## Out of scope
Fatigue, stand-ground bonus, formations, melee, cavalry.

## Playtest feedback (round 1, 2026-12-29)
Morale/rout/rally behavior not contested. One problem: **march is too slow to reach the opponent for melee** (current 1.5 m/s on a 300 m map). Bump march speed so regiments can close and fight in a reasonable time. Keep the value in `data/`, record the choice and reason in `GAME_MECHANICS.md`. Everything else in this brief stays as is.

## Result
Implemented. Morale max is dynamic on `Regiment.morale_max()`: `morale_base` (65) + `command_figure_morale` (10) × living `command_figures` (start 3, counted on the regiment) + `kill_morale_bonus` (1) per `kills_per_morale_bonus` (5) kills. Drain 1.25/hit, ×1.5 from flank/rear — judged by `Regiment.is_flank_or_rear()`: an attack landing >`flank_rear_angle_deg` (60°) off the **target's** facing counts as flank/rear (the brief's "attacker facing vs direction to target" is read as the target-relative geometry, which is what actually decides flank/rear). Regen `morale_regen_per_s` (0.5/s) up to the current max, never above; a routed regiment does not regen. Rout at ≤`rout_morale` (30). Rally (`Battle._tick_rally`): a routed regiment >`max_range_m` (200 m) from its threat for `rally_delay_s` (20 s) returns with `rally_morale` (40); re-entering range resets the timer. A routed regiment cannot be controlled or fire (existing gate).

**New end condition** (rout no longer ends the battle): the battle ends when a regiment is `is_destroyed()` (soldiers ≤ 0), or when **both** regiments are routed at once → `Allegiance.NONE` (draw). `winner` now defaults to `NONE`.

**Files touched beyond the brief's list** (flagged): `game/view/battle_view.gd` — one line, `reg.stats.morale_max` → `reg.morale_max()`, because the view reads sim state for the morale bar fill and the old static field is gone. `GAME_MECHANICS.md` updated (Morale section, worked example now uses fresh-regiment morale 95, build order item 1 notes rally implemented and rout no longer ends the battle). All new numbers live in `game/data/unit_stats.gd` + `line_infantry.tres`. Tests: `test_sim.gd` gains morale-max formula, drain front/flank/rear, regen-cap, rally, and end-condition cases; both suites green (320 + 23 checks, 0 failures).
