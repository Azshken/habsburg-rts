# Task 008: visible formation changes

## Goal
Formation changes must be seen: soldiers visibly move into their new formation slots during the 4 s change, like in Cossacks II. Today (task 006) only the background state changes; soldiers do not move into the new formation visually.

## Cossacks behaviour (reference)
- Line: wide, shallow front — maximum fire frontage.
- Column: narrow, deep files — fast marching, weak frontage.
- Square: hollow block, faces outward — anti-cavalry.
- On a formation order the soldiers run to their new slot positions over time (no teleporting); the regiment is mid-transition while re-forming, which matches the existing "no bonus while changing" rule.

## Rules
- Define per-formation slot layouts relative to the regiment centre (line wide/shallow, column narrow/deep, square hollow) in `game/sim/regiment.gd` or `game/data/`.
- During the 4 s change each soldier moves from its current position to its new slot at a re-form speed (`re_form_speed_mps`, data/); soldiers arrive progressively. No snapping/teleporting.
- While idle, soldiers stand in their formation slots (current positions must match the layout, not a loose clump).
- Slots follow the regiment's facing while marching/turning.
- Performance: keep the task 003 approach (buffer writes, Y-buckets); no per-sprite Node2D; stay within the `docs/perf.md` budget.

## Files
- `game/sim/regiment.gd` — slot layouts, per-soldier position/re-form state.
- `game/view/battle_view.gd` — render soldier positions from sim state.
- `game/data/unit_stats.gd`, `game/data/line_infantry.tres` — re-form speed, slot dimensions.
- `game/tests/test_sim.gd` — tests.

## Done when
- Tests cover: slot positions per formation; soldiers move toward slots over time (no teleport); after the change completes the regiment matches the formation layout.
- Visual check: screenshots of line → column → square showing soldiers mid-move and in place.
- All existing tests pass; the developer playtests the re-form visually.

## Out of scope
- New formations, facing animations, melee, camera.
