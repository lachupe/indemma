---
id: "PERF.306"
kind: "perf"
status: "open"
priority: "P1"
area: "perf"
renamed_from: []
owner: "Shaders track"
verification: {"measurement": "Close with no redundant presents during save, no writes added during play, unchanged stamp and next start"}
topic_plan: "docs/plan/shader-track.md"
fast_check: "closing_panel_smoke, unseen_window_smoke and shader_warmup_smoke"
deep_check: "Vulkan final save, next load and matched quit timing"
review: {"reviewer": "Codex GPT-6 /root/review306", "model": "Codex GPT-6 high", "day": "2026-12-29", "sha": "c75cfa77f16f", "verdict": "land", "check": ["closing_panel_smoke", "unseen_window_smoke", "shader_warmup_smoke", "no_early_open_smoke"], "measured": "RTX 5070 Ti Mobile ABBA on 11d28518f3. Closing panel 615 to 212.5 ms, presentation opportunities 11 to 0 in both pairs, ending twice, four whole caches and next start accepted 69.9 MiB. Total 3636.5 to 3522 ms, cache wait 2728.5 to 3237.5 ms. No demonstrated save speedup. Three warm reload compile stalls have no paired control. Clean main merge keeps all 5 files identical and final gate passed.", "source": "storage/perf/close-1229/review.md", "topic": {}, "recorded_by": "01a2b4c5-aa10-7630-bc22-aa529cc8c9ac"}
implementers: ["01a2b4c5-aa10-7630-bc22-aa529cc8c9ac", "Shaders track"]
stage: "handed-over"
branch: "perf/quit-cache-1229@c75cfa77f16fc81fd0f3c80b59ae83a5a57abb12"
worktree: "mume3d-quit-cache-1229"
stage_note: "Panel 615 to 212.5 ms. Enabled draws 11 to 0 during save, two ending draws, warm restart. No proven driver speedup. Merged new main. Import and gate passed."
assignment: {"session": "01a2b4c5-aa10-7630-bc22-aa529cc8c9ac", "name": "Shaders track", "machine": "archalpha", "worktree": "mume3d-quit-cache-1229", "branch": "perf/quit-cache-1229@c75cfa77f16fc81fd0f3c80b59ae83a5a57abb12", "started": "2026-12-29T03:13:10Z"}
---

# PERF.306 — Avoid redundant rendering while the final pipeline cache is saved
## Goal and scope

User, 2026-12-29 “Keep going. While we wait for the laptop tests, investigate why saving the shader cache takes 13 seconds on exit. Can we speed that up without causing freezes during play? Build, test, land.”

The user's 18:31:01 quit took 13,191 ms, 12,983 keeping 638.9 MB of pipelines. The main thread waited 5,832 ms on a lock and later blocked on disk and GPU. Godot 4.7.2 holds the rendering device lock for Vulkan cache serialization. Remove competing redraws only between a displayed closing panel and completion of the fast quit's bounded cache wait. Measure time, do not claim a driver speedup. Preserve all saves, deadlines, cache integrity, stamp proof and the on-screen closing steps. No change during play, to map appearance or shader coverage. Follow 0478, 0536, 0539, 0561 and 0576. Keep PERF.305 separate.

Facts render.pipeline_cache_saved (PipelineCacheSeal) and window.unseen_draw (UnseenWindow). No new writer.

## Acceptance

- Process events and the cache worker to completion without repeatedly presenting the same closing frame. Restore presentation for the final step. Hidden or unconfirmed panels must still be able to appear.
- Retain the single quit save after growth and no save during play. Check an actual Vulkan write and next launch. Record before and after timing limits.

## Validation

closing_panel_smoke, unseen_window_smoke, shader_warmup_smoke, no_early_open_smoke and a Vulkan cache write probe.

## Independent review 2026-12-29 · 11d28518f37f · Codex GPT-6 /root/review306

- reviewer: Codex GPT-6 /root/review306
- model: Codex GPT-6 high
- day: 2026-12-29
- sha: 11d28518f37f
- verdict: land
- check: closing_panel_smoke, unseen_window_smoke, shader_warmup_smoke, no_early_open_smoke
- measured: RTX 5070 Ti Mobile ABBA. Closing panel 615 to 212.5 ms, presentation opportunities 11 to 0 in both pairs, ending twice, four whole caches and next start accepted 69.9 MiB. Total 3636.5 to 3522 ms, cache wait 2728.5 to 3237.5 ms. No demonstrated save speedup. Three warm reload compile stalls have no paired control. Gate 8/8 and 12 Python modules.
- source: storage/perf/close-1229/review.md
- recorded_by: 01a2b4c5-aa10-7630-bc22-aa529cc8c9ac

## Independent review 2026-12-29 · c75cfa77f16f · Codex GPT-6 /root/review306

- reviewer: Codex GPT-6 /root/review306
- model: Codex GPT-6 high
- day: 2026-12-29
- sha: c75cfa77f16f
- verdict: land
- check: closing_panel_smoke, unseen_window_smoke, shader_warmup_smoke, no_early_open_smoke
- measured: RTX 5070 Ti Mobile ABBA on 11d28518f3. Closing panel 615 to 212.5 ms, presentation opportunities 11 to 0 in both pairs, ending twice, four whole caches and next start accepted 69.9 MiB. Total 3636.5 to 3522 ms, cache wait 2728.5 to 3237.5 ms. No demonstrated save speedup. Three warm reload compile stalls have no paired control. Clean main merge keeps all 5 files identical and final gate passed.
- source: storage/perf/close-1229/review.md
- recorded_by: 01a2b4c5-aa10-7630-bc22-aa529cc8c9ac
