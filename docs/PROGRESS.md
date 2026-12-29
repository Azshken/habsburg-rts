# Progress
Keep this file under 60 lines. Replace old detail instead of adding to it.

## Now
Nothing in progress. Next up: 004 (formations).

## Done
- First prototype: a simple game runs
- Task 001: select and march (left-click select, right-click march, no fire while marching)
- Task 002: sprite perf measured (`docs/perf.md`) — 5,000 sorted soldiers at 66 fps, target met. Sorting by Y is the expensive part (script ~14 ms/frame at 5k); at 10k sorted it drops to 32 fps.
- Task 003: sprite updates cheaper — buffer write + Y-buckets + order every 6th frame + shader TIME anim; 5k sorted script ~14.2 → ~3.6 ms/frame, <5 ms target met (`docs/perf.md`). Playtested, overlaps look consistent.

## Next
- 004: column, square and rally (formations)

## Decisions
- Godot 4, typed GDScript, 2D sprites

## Known problems
- No camera: regiments can march off-screen (fine for 300 m prototype)
- Tests split: root `tests/` vs `game/tests/` — consolidate later
- March speed / turn rate in `data/` are untested starting values
- Godot 4.7.2: `get_instance_transform_2d()` does not reflect `.buffer` writes, so the tests/perf buffer spot-check reports false MISMATCH; trust screenshots and script ms instead
