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