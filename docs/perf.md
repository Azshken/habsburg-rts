=== task 002 sprite perf: warmup 2s, measure 10s per case ===
GPU: AMD Radeon Graphics (radeonsi, renoir, ACO, DRM 3.64, 7.3.11-200.fc44.x86_64) | window: 1280x720 | renderer: gl_compatibility
soldiers  sort   avg_fps  worst_frame_ms  script_ms_per_frame
    1000  off       336.8            4.11               1.619
    1000  on        181.8            6.46               4.171
    5000  off       171.6            8.33               4.906
    5000  on         66.2           16.67              14.179
   10000  off        94.5           10.88               9.433
   10000  on         32.4           32.32              29.711
Target met: 5,000 sorted soldiers at 66.2 fps (>= 60).

## Task 003: cheaper sprite updates (script time under 5 ms at 5,000 sorted)

Environment note: these runs use **llvmpipe** (Mesa 26.3.2 software rasterizer),
gl_compatibility, 1280x720 — not the radeonsi GPU of the task 002 table above.
fps and worst-frame here are GPU-bound and **not comparable** to that table;
the harness "Target MISSED (<60 fps)" line is a software-rasterizer artifact.
`script_ms_per_frame` (CPU, measured inside `_update_soldiers`) is the
comparable metric and the one task 003 targets. All six cases (1k/5k/10k x
off/on) were rerun after every step; a buffer spot-verify printed `OK` on
every run of every step.

Steps tried in order, each kept because it helped (script ms/frame):

| step | change | 5,000 sorted | 1,000 on | 10,000 on |
|---|---|---|---|---|
| baseline | task 002 code, per-instance setters + sort | 10.125 | 1.717 | 21.601 |
| +1 | one `PackedFloat32Array` -> `multimesh.buffer` (12 floats/instance: 8-float 2D transform + custom RGBA) | 9.828 | 1.659 | 20.963 |
| +2 | bucket sort by screen Y (one bucket per pixel row) replaces comparison sort | 4.282 | 0.851 | 8.665 |
| +3 | recompute draw order every 6th frame (positions still update every frame) | 3.645 | 0.726 | 7.373 |
| +4 | animation frame picked in shader from `TIME` (script writes only a phase offset + direction row) | 3.556 | 0.694 | 7.237 |
| final rerun | same code, confirmation run | 3.614 | 0.721 | 7.203 |

Result: 5,000 sorted soldiers at **3.6 ms/frame script time, under the 5 ms
goal** (was 10.1 ms on this renderer, 14.2 ms on the task 002 GPU run).

Honesty notes:
- Step 1's gain was small here (~3%); the big win is step 2 (buckets). Step 4's
  delta (~2%) is within run-to-run noise — untouched unsorted cases moved
  ~3% between runs too — but it strictly removes per-instance script work, so
  it was kept.
- Step 3 is visually identical in this scene because soldier Y never changes;
  in a game scene with moving Y the draw order may be up to 6 frames stale,
  which is the intended trade of the step.
- Overlap check: final version run plus a saved 5,000-sorted screenshot
  (`-- --shot`) was inspected; blocks layer consistently (lower sprites on
  top, none popping out of order), no obvious overlap errors. The wide red /
  thin cyan bands in the shot are march-direction colors of mid-turn blocks,
  not a sort artifact.

Manual re-run of the test:
=== task 002 sprite perf: warmup 2s, measure 10s per case ===
GPU: AMD Radeon Graphics (radeonsi, renoir, ACO, DRM 3.64, 7.3.11-200.fc44.x86_64) | window: 1280x720 | renderer: gl_compatibility
soldiers  sort   avg_fps  worst_frame_ms  script_ms_per_frame
    1000  off      1283.0            1.80               0.506
    1000  on       1207.5            1.39               0.550
    5000  off       318.9            3.33               2.733
    5000  on        298.7            4.15               2.921
   10000  off       162.2            6.36               5.611
   10000  on        154.7            7.27               5.928
Target met: 5,000 sorted soldiers at 298.7 fps (>= 60).