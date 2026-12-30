# Progress
Keep this file under 60 lines. Replace old detail instead of adding to it.

## Now
- 011 recruits — subagent running. Then the user playtests the 009–011 batch and we fix from notes (workflow change 2026-12-30).

## Done
- First prototype: a simple game runs
- Task 001: select and march (left-click select, right-click march, no fire while marching)
- Task 002: sprite perf measured (`docs/perf.md`) — 5,000 sorted soldiers at 66 fps, target met. Sorting by Y is the expensive part (script ~14 ms/frame at 5k); at 10k sorted it drops to 32 fps.
- Task 003: sprite updates cheaper — buffer write + Y-buckets + order every 6th frame + shader TIME anim; 5k sorted script ~14.2 → ~3.6 ms/frame, <5 ms target met (`docs/perf.md`). Playtested, overlaps look consistent.
- Task 004: keyboard controls — WASD steps relative to facing, Q/E hold rotate at 10°/s, Shift+Q/E accumulate 22.5° aim steps (execute on Shift release), R about-face (1 s wind-up), Backspace restart, right-click hold-to-aim destination rectangle. Two playtest rounds, feels good.
- Task 005: morale bar — dynamic max (base 65 +10/command figure +1/5 kills), drain 1.25/hit ×1.5 flank/rear (target-relative, >60° off facing), regen 0.5/s capped at max, rout ≤30, rally back at 40 after 20 s out of 200 m range. Rout no longer ends the battle: end is destroyed, or both routed → draw. Playtest round 1: behavior fine; march speed bumped 1.5 → 3.0 m/s (couldn't reach melee).
- Task 006: formations (line/column/square) — 4 s change time, no bonus while changing, column 1.5× march speed, square cannot move; stand-ground (60 s idle line / 5 s idle square → 25% less morale loss). Keys 1/2/3, HUD shows formation. Playtested, works.
- Task 007: rally removed — rout → panic, flees at 10 m/s until out of enemy range or 20 s, then halts, control returns, morale 40. Backward march 1.0 m/s. Morale regen 0.25/s only outside combat (combat ends 60 s after last shot); +0.5 per hit landed while firing. Playtested, works. Note: enemy never pursues, so scenario battles stalemate — tests updated to assert that; pursuit is a possible follow-up.
- Task 008: visible formation changes — soldiers run into slot layouts during the 4 s change; re-form outlives the window until the last soldier arrives; compact square (2.0 m spacing); casualties close ranks into the adapted layout; fixed formation change aborting on depleted regiments. Playtested, works.
- Task 009: villages — 3 neutral villages, militia garrisons (30 men), capture = clear militia + hold centre 10 s (timer pauses when the holder leaves, resets on side change), ownership HUD. Playtest pending in the 009–011 batch.
- Task 010: powder & supplies — stockpiles per side (start 100 powder / 50 supplies), each owned village produces 0.5 powder/s + 1 supply/s, 5 powder per volley (C2 ref), no powder = no fire (both sides), HUD stockpiles. Playtest notes: starting powder is a balance question (40 stalemates); militia volleys don't spend powder yet.

## Next
- Plan (2026-12-30, from `docs/C2_MODDING_REFERENCE.md`): Phase A base strategy game — 009 villages + capture (brief written), 010 powder & supplies, 011 recruits, 012 victory/defeat, 013 minimal enemy AI. Phase B individual units — unit-type stat blocks (fusilier three-zone fire from the reference), cavalry, artillery.
- barracks entity deferred — see Decisions

## Decisions
- Godot 4, typed GDScript, 2D sprites
- Morale, controls and stand-ground decisions recorded in `GAME_MECHANICS.md` (2026-12-29)
- 2026-12-30: rally removed — a rout must feel like real lost progress. Routed regiment panics and flees at 10 m/s until out of the enemy's shooting range or 20 s, then halts and returns to player control with morale 40. Barracks / return-to-barracks deferred: no barracks entity in the prototype yet.
- 2026-12-30: economy and village capture kept (SKILL.md open decision resolved). Unit and village numbers reuse `docs/C2_MODDING_REFERENCE.md` where published; **(reading)** values are untested starting values.

## Known problems
- No camera: regiments can march off-screen (fine for 300 m prototype)
- Tests split: root `tests/` vs `game/tests/` — consolidate later
- Turn rate in `data/` is still an untested starting value (march speed fixed at 3.0 m/s in task 005 playtest)
- Godot 4.7.2: `get_instance_transform_2d()` does not reflect `.buffer` writes, so the tests/perf buffer spot-check reports false MISMATCH; trust screenshots and script ms instead
