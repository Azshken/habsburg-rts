# Task 002: measure thousands of animated sprites

## Goal
Find out whether the planned rendering approach is fast enough, before the game depends on it.

## Rules
- Build a separate scene, `tests/perf/perf.tscn`. Do not change the game.
- Generate a placeholder sheet in code: 8 columns (frames) x 8 rows (directions), 48x64 px cells.
- One `MultiMeshInstance2D` with `use_custom_data`, using the shader in SKILL.md. No node per soldier.
- Soldiers march in blocks of 120, animate, and turn at the screen edges.
- Measure 1,000, 5,000 and 10,000 soldiers, each with and without sorting by screen Y every frame.
- Warm up 2 s, measure 10 s per case, then print a table and quit.
- Report average fps, the slowest frame in ms, and script time spent updating instances.

## Done when
- `godot --path . --disable-vsync res://tests/perf/perf.tscn` runs all six cases and prints the table.
- The developer has run it on the laptop and the results are saved in `docs/perf.md`, with the GPU name and window size.

## Target (proposed)
5,000 soldiers, sorted, at 60 fps: a 16.7 ms frame budget, which the game logic must also fit into later.

## Out of scope
Optimizing, real art, combat. If the target is missed, report which case fails and stop.
