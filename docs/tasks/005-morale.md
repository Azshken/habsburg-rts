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
