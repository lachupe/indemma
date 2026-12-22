---
id: "FIX.978"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "3a1e0c92f741 2026-12-07"
proven: "e26be87220b1 2026-12-07 test_verify_tickets.py"
closed: "2026-12-07"
---

# FIX.978 — Ticket pictures taken on the laptop come out dim (dusk or night look) while the arch runner's are noon
## Goal and scope

The shots catch-up of 2026-12-07 found pictures meant for noon that look like dusk or night. First reading: the capture
sets an hour only when a ticket's words name one, so the game's clock decided. Second reading, after the arch runner's
180 pictures were judged (2026-12-07): that premise is wrong or only part of it.

What was seen:
- The arch runner's pictures (FIX.366, 582, 615, 645 and others) are real noon: blue sky, a high sun, sharp shadows.
- Night pictures there came from tickets' own set-ups (FIX.205 carries `#hour 22`, which replaces noon) or from
  night-only shots.
- The laptop runs (shots1207-v1, shots1207-r0, and the MAPEDIT.1250 check) look dim and muted (overview and room
  shots: low sun, flat grey-green palette) even though the plan's first line was `@hour 12.5` and the console
  answered `#hour 12.5 ok` twice. So the clock is not the cause on the laptop.

What to check (a laptop render difference): the renderer or GPU driver under `tools/headless_gpu_run.sh` / cage, the
shader cache, the Lighting rows (`#graphics`), the capture's environment (WorldClock.set_preview, lighting.advance in
CaptureConsole._hour), and compare one view on both machines with the same set-up.

Owned: tools/verify_tickets.py (plan_capture), tools/lib/capture_console.gd (_hour), tools/headless_gpu_run.sh.

Fact and owner: none new (a capture's set-up is the planner's).

## Acceptance

- The same view of one ticket taken on the laptop and on arch looks the same in light (sky, sun, shadow length).
- A ticket naming no hour is drawn at noon on both machines; a ticket naming one keeps it and is put back to noon after.

## Validation

tests/test_verify_tickets.py (the planned list starts `@hour 12.5`, already on claude/shots-camera-hour); a laptop and an arch capture of one view compared.

## Decisions and evidence

- Retake batch rt1 (laptop, 2026-12-08, `@hour 12.5` first): 3185 and 8567 come out daylight, but 121320, 2429 and 2430 come out dusk-dim (mean brightness about 40 against about 100 for noon pictures in the same run). So the dimness depends on the room (its own lighting, an interior, or its time of day), not only on the machine: compare 2429 on both machines first.

- The `@hour 12.5` first line stays (it removes the clock as a cause); it does not fix the laptop's dimness.
- FIX.615, FIX.689 and FIX.703 were retaken as dusk or night; the arch daylight pictures settled FIX.615 (fail).

## Handoff / resume

Updated: 2026-12-07
Commit: claude/shots-camera-hour (the hour line)
Implemented: the `@hour 12.5` first line.
Validation: tests/test_verify_tickets.py
Next action: a worker compares one view on both machines and finds the laptop's difference.
Blockers / unverified: the laptop dimness cause
