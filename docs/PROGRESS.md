# Progress
Keep this file under 60 lines. Replace old detail instead of adding to it.

## Now
Nothing in progress. Next up: 003 (needs a brief in `docs/tasks/`).

## Done
- First prototype: a simple game runs
- Task 001: select and march (left-click select, right-click march, no fire while marching)
- Task 002: sprite perf measured (`docs/perf.md`) — 5,000 sorted soldiers at 66 fps, target met. Sorting by Y is the expensive part (script ~14 ms/frame at 5k); at 10k sorted it drops to 32 fps.

## Next
- 003: column, square and rally

## Decisions
- Godot 4, typed GDScript, 2D sprites

## Known problems
- No camera: regiments can march off-screen (fine for 300 m prototype)
- Tests split: root `tests/` vs `game/tests/` — consolidate later
- March speed / turn rate in `data/` are untested starting values
