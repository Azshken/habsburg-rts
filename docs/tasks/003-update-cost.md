# Task 003: make sprite updates cheaper

## Goal
At 5,000 sorted soldiers, cut script time from about 14.2 ms per frame to under 5 ms.

## Rules
- Change only `tests/perf/`. Read the existing code first.
- Try these in order. After each one, rerun all cases and record the result.
  1. Write all instances with one `PackedFloat32Array` assigned to `multimesh.buffer`, not one call per instance. With 2D transforms and custom data this is 12 floats per instance.
  2. Replace comparison sorting with buckets by screen Y (one bucket per pixel row).
  3. Recompute the draw order every 6th frame. Positions still update every frame.
  4. Pick the animation frame in the shader from `TIME`, so scripts do not update it.
- Skip a step that is already done and say so.
- Keep a change only if it helps.

## Done when
- `docs/perf.md` has a before and after table, one row per step.
- The developer has run the final version and sees no obvious overlap errors.

## Out of scope
Combat, formations, GDExtension or C#. If the target is still missed, report and stop.
