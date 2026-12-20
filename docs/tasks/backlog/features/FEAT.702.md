---
id: "FEAT.702"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "Performance track"
verification: {"scenario": "Select each Linux backend and check game command, startup stages and settled frames"}
topic_plan: "self"
fast_check: "launcher_graphics_smoke"
deep_check: "launcher_run_smoke and matched Arch profiles"
implementers: ["01a290c2-06ff-7c60-91dc-9acfb5a0ec71", "Performance track"]
stage: "handed-over"
branch: "feat/linux-display-1220"
worktree: "mume3d"
stage_note: "918fd30b08 launcher and telemetry gated 5/5 + 7 Python modules. Arch comparison queued after win1300-1220. Keep open for results and independent review."
assignment: {"session": "01a290c2-06ff-7c60-91dc-9acfb5a0ec71", "name": "Performance track", "machine": "archalpha", "worktree": "mume3d", "branch": "feat/linux-display-1220", "started": "2026-12-20T17:19:17Z"}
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
