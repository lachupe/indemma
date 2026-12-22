---
id: "FEAT.702"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "Select each Linux backend and check game command, startup stages and settled frames"}
topic_plan: "self"
fast_check: "launcher_graphics_smoke"
deep_check: "launcher_run_smoke and matched Arch profiles"
landed: "918fd30b08ee 2026-12-20"
implementers: ["01a290c2-06ff-7c60-91dc-9acfb5a0ec71", "Performance track"]
review: {"reviewer": "Orga reviewer subsession 2026-12-22 (Claude)", "model": "claude-opus-5-6", "day": "2026-12-22", "sha": "918fd30b08", "verdict": "land", "check": ["launcher_graphics_smoke", "launcher_run_smoke"], "source": "<storage>/orga-audit-1221/review-30.md", "landed": "918fd30b08ee 2026-12-20", "topic": {}, "recorded_by": "de1f7735-7aa1-43a8-b8e6-bbcdf0609d17"}
---

# FEAT.702 — Linux game display driver choice in the launcher and matched XWayland and Wayland profiles
## Goal and scope

User on 2026-12-20 requested “Test actual XWayland vs native Wayland on Arch, same scene, resolution and settings. Also profile the individual room preparation stages so we know where those 58 seconds go. add driver selection”

Keep ADR 0298 machine detection and start.graphics (GraphicsSettings.store_preset) intact. LauncherGraphics owns a separate launcher preference. LauncherRun passes it to the game on Linux. Preserve the current default. Collect evidence for the reported slow startup without changing preparation order.

## Acceptance

- Linux Graphics offers Auto, Native Wayland and X11 (XWayland). Play saves the choice across presets and restarts. Auto, invalid preferences and other platforms keep the old command.
- Compare real XWayland and native Wayland on the same Arch scene and settings. Report actual sizes and frame timings.
- Record RoomFill stage timings and distinguish elapsed time from measured work.

## Validation

Run launcher_graphics_smoke and launcher_run_smoke. Check startup logs and matched offscreen game runs.

## Decisions and evidence

Use an isolated compositor and sandbox profile. Ubuntu remains a separate verification target.

## Handoff / resume

Arch performance track, implementation pending.

## Arch verification 2026-12-20

918fd30b08, full gate passed. Scratch storage/perf/vsync1220/recovery/compare/REPORT.md, frames.csv, stages.csv and pair logs. Native Wayland 106.04 FPS, real XWayland 144.54 at 240 Hz, identical camera, 2560×1440, Full, VSync on, cap off, warm caches. Cold RoomFill 54.58 s includes wall facts 15.72 s, all seven measured sections 24.51 s, read 4.85 s and other elapsed 25.22 s. No sustained slowdown on Arch. Ubuntu remains unverified. First-start UI in size/runtime/ui.png.

## Independent review 2026-12-22 · 918fd30b08 · Orga reviewer subsession 2026-12-22 (Claude)

- reviewer: Orga reviewer subsession 2026-12-22 (Claude)
- model: claude-opus-5-6
- day: 2026-12-22
- sha: 918fd30b08
- verdict: land
- check: launcher_graphics_smoke, launcher_run_smoke
- source: <storage>/orga-audit-1221/review-30.md
- recorded_by: de1f7735-7aa1-43a8-b8e6-bbcdf0609d17
