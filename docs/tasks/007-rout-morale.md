# Task 007: rout without rally, morale changes, backward march

## Goal
A rout must feel like real lost progress: remove the rally. Morale regen becomes slower and stops in combat; landing hits by firing wins morale back. Backward steps are slower than forward.

## Rules
- Remove rally (current: out of enemy range 200 m for 20 s → return with 40). New: at rout the regiment enters panic: no control, no firing; it runs away from the enemy at panic speed `panic_speed_mps` (10 m/s, data/) until it is out of the enemy's shooting range (`max_range`) or `panic_s` (20 s, data/) has elapsed, whichever comes first. Then panic ends: the regiment halts, the player regains control, and morale is set to `panic_recover_morale` (40, data/) so it does not instantly re-rout. No regen while panicked.
- Battle end unchanged: a regiment destroyed, or both routed at once → draw.
- Backward movement (S / backward step) speed 1.0 m/s (`backward_speed_mps`); forward march stays 3.0 m/s.
- Morale regen: passive 0.25/s (was 0.5/s), only when NOT in combat. Combat state: starts when the regiment fires or is fired at; ends 60 s after the last such event (`combat_end_s`).
- Firing wins morale back: +0.5 per hit landed on the enemy (`fire_hit_morale`), capped at current max.
- All new/changed values live in `game/data/` (`unit_stats.gd`, `line_infantry.tres`).
- Update the existing rally tests in `game/tests/test_sim.gd` to the new rules; every `sim/` rule needs a test.

## Files
- `game/sim/regiment.gd`, `game/sim/battle.gd` — panic state, combat state, fire-hit morale, backward speed.
- `game/data/unit_stats.gd`, `game/data/line_infantry.tres` — new values.
- `game/tests/test_sim.gd` — tests.
- `GAME_MECHANICS.md` — update the Morale and Rout sections to match.

## Done when
- Tests cover: rout triggers panic and the regiment flees away from the enemy at 10 m/s; panic ends when out of enemy shooting range or after 20 s; after panic it halts, control returns, morale 40; backward speed 1.0 m/s; passive regen 0.25/s and disabled in combat; combat ends 60 s after last engagement; +0.5 morale per hit landed while firing.
- All existing tests pass; the developer playtests rout, backward march and morale.

## Out of scope
- Barracks entity / return-to-barracks (deferred by design). Enemy AI changes, melee, cavalry, fatigue, camera.
