# Progress
Keep this file under 60 lines. Replace old detail instead of adding to it.

## Now
Nothing in progress. Next up: 005 (morale).

## Done
- First prototype: a simple game runs
- Task 001: select and march (left-click select, right-click march, no fire while marching)
- Task 002: sprite perf measured (`docs/perf.md`) — 5,000 sorted soldiers at 66 fps, target met. Sorting by Y is the expensive part (script ~14 ms/frame at 5k); at 10k sorted it drops to 32 fps.
- Task 003: sprite updates cheaper — buffer write + Y-buckets + order every 6th frame + shader TIME anim; 5k sorted script ~14.2 → ~3.6 ms/frame, <5 ms target met (`docs/perf.md`). Playtested, overlaps look consistent.
- Task 004: keyboard controls — WASD steps relative to facing, Q/E hold rotate at 10°/s, Shift+Q/E accumulate 22.5° aim steps (execute on Shift release), R about-face (1 s wind-up), Backspace restart, right-click hold-to-aim destination rectangle. Two playtest rounds, feels good.

## Next
- 005: morale bar (dynamic base, rout 30 / rally 40) — `docs/tasks/005-morale.md`
- 006: formations (column, square) and stand-ground — `docs/tasks/006-formations.md`

## Decisions
- Godot 4, typed GDScript, 2D sprites
- Morale, controls and stand-ground decisions recorded in `GAME_MECHANICS.md` (2026-12-29)

## Known problems
- No camera: regiments can march off-screen (fine for 300 m prototype)
- Tests split: root `tests/` vs `game/tests/` — consolidate later
- March speed / turn rate in `data/` are untested starting values
- Godot 4.7.2: `get_instance_transform_2d()` does not reflect `.buffer` writes, so the tests/perf buffer spot-check reports false MISMATCH; trust screenshots and script ms instead
