---
id: "FEAT.327"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
closed: "2026-11-27"
---

# FEAT.327 — Mobile iGPU default: 3D render scale below 1.0 (laptop pixel-bound at 1920x1200)
Area: render settings (`src/runtime/render/graphics_settings.gd`, renderer choice)
Depends on: FIX.575 (measure again after it)

## Goal and scope

On the laptop the frame is pixel-bound: at 3D render scale 0.5 Bree 49 -> 19 ms GPU, open land 32.5 -> 10, first
person 33 -> 17. At 1.0 the views cost 25-35 ms at ~1600 MHz, the whole 30 fps budget before any throttling, and the
user's run sat at 400-450 MHz. Choose a default 3D scale below 1.0 for the Mobile renderer on integrated GPUs (about
0.7 to try), the user's own choice still winning.

## Acceptance

- Laptop default start: Bree view <= 33 ms GPU at the clocks of a normal session; the picture still reads (user's look).

## Validation

render_probe --scale=0.7 on the laptop; a picture for the user.

## Decisions and evidence

Evidence: sibling `storage/perf/laptop-7fps-2026-11-20.md` (raw runs in `storage/perf/laptop-7fps-2026-11-20/`), "Q2". Advised by Fable, 2026-11-20. A look decision for the user (how soft is acceptable).

Measured 2026-11-20 17:30 (laptop, off screen, render_probe --scale=0.7 --shots=1, GPU ms at scale 1.0 -> 0.7):
Bree 34.2 -> 18.0, zoom 150 37.2 -> 26.5, first-person town 27.1 -> 18.0, open land 28.8 -> 15.8, forest 23.6 -> 17.6.
Pictures (1.0 left, 0.7 right): sibling `storage/perf/laptop-7fps-2026-11-20/scale07/` (crop_*: 1:1 middle of the
screen; compare_*: whole views). Shown to the user; the user, 2026-11-20: "Yes, make it a default for the laptop." Done on perf/laptop-7fps: RendererChoice.default_scale() 0.7 on an integrated GPU or a CPU device (INTEGRATED_SCALE), the menu's 67 % now 70 %; a start whose scale is the automatic one switches by itself, a chosen one stays.

## Handoff / resume

Updated: 2026-11-20 CET
Commit: none (filed from the laptop 7 fps investigation, branch perf/laptop-7fps)
Implemented: nothing
Validation: none yet
Next action: land; the user checks the laptop's start draws at 70 %
Blockers / unverified: the user's taste for a softer picture
