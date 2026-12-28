# Shader cache retention from 0.4.3 to 0.5.0

Keep compatible caches across releases. In this test, restoring the old cache and stamp saved 64.1 seconds
of the 92.7-second held shader pass. The inherited cache occupied an extra 19.9 MiB after the update.
There was no evidence of a slower restart. A single pair cannot establish a lasting speed advantage or
predict the cost after many updates.

## What was measured

The tagged clients ran the shader warm-up in five separate Godot processes. Each ran the active catalogue,
opened a synthetic view and finished its background pass and save. No map or network connection was needed.
This measures the combined effect of shader translations, Vulkan pipeline data and the per-device stamp.
It does not measure packaged game startup, world loading or the native pipeline hit rate.

Both versions used Godot 4.7.2, Mobile Vulkan on the same RTX 3060 Ti and driver, 256 × 256 offscreen,
with the driver disk cache disabled. Imports ran separately. Each launch had isolated data, configuration
and cache directories. Each inherited run copied the preceding application data into a new directory and
verified file contents before launching. The original seed stayed untouched. Each Vulkan header passed
validation and the engine reported loading the expected number of bytes to its displayed precision.

## Results in launch order

| Version and starting state | Held cases | Later cases | Shader misses | Held (s) | Background (s) | Process (s) | Peak RSS (MiB) |
|---|---:|---:|---:|---:|---:|---:|---:|
| 0.4.3 empty | 526 | 0 | 68 | 72.414 | 0 | 88.231 | 2,302 |
| 0.5.0 from 0.4.3 | 211 | 364 | 25 | 28.622 | 1.411 | 45.650 | 2,104 |
| 0.5.0 empty | 575 | 0 | 73 | 92.745 | 0 | 108.024 | 2,292 |
| 0.5.0 restart after empty | 0 | 450 | 0 | 0 | 7.234 | 21.592 | 1,883 |
| 0.5.0 restart after upgrade | 0 | 450 | 0 | 0 | 3.806 | 18.626 | 1,909 |

The first 0.5.0 launches completed identical sets of 575 distinct cases. With the previous stamp,
364 unchanged cases moved to the background. Both restarts matched the stamp and completed the same
450 representative cases. None skipped a case, timed out or triggered a DRAW request.

Each restart counted 1 canvas, 1,140 surface and 459 specialization requests despite zero shader misses.
The engine counts requests even when restoring cached work. The initial 0.5.0 passes also counted 1,140
surface requests each, with 578 specialization requests on upgrade and 689 from empty. Differences in
ordering and visibility can affect which specializations the renderer requests.

## Storage and timing limits

0.4.3 saved 44.81 MiB of Vulkan data. After the update, the inherited Vulkan file measured 59.50 MiB
and the fresh file 44.77 MiB. Translation directories occupied 17.55 and 12.42 MiB. Using the original
byte counts, the respective differences were 14.73 and 5.14 MiB. Sizes stayed flat on both restarts.
The extra bytes cannot be classified as obsolete from file size alone.

The process clock covered the launcher through exit and excluded slot waits and directory copying.
The upgrade copy took 65 ms. Restart copies took 13 ms after empty and 279 ms after upgrade.
The host was shared and the order fixed. Repeat the comparison on more releases and devices before
considering any change to cache retention.
