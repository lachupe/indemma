---
id: "FIX.993"
kind: "fix"
status: "open"
priority: "P1"
area: "perf"
renamed_from: []
owner: "unassigned"
---

# FIX.993 — The HUD's action buttons and target bar rebuild on the main thread: 15.1 s and 8.3 s of one tour
## Goal and scope

Under PERF.50 (blocked frame time under 15 ms). The arch laptop-preset tour on perf/14b-dressing (RAN line: cumulative usec per
FrameBudget owner) put two HUD owners at the top, above room building:
hud.action_buttons 15.1 s, room.build 12.5 s, hud.target_bar 8.3 s, dress.lay.settle 5.6 s, cover_clutter 5.5 s.
The HUD should cost next to nothing while the player walks: find what these two redo per frame (layout, texture or text rebuilds on
unchanged state) and make them work only when their input changes.

Owned paths: src/runtime/hud/ (action buttons, target bar).

## Acceptance

- In the same tour both owners fall below 1 s each; nothing else on the HUD changes in look or behavior.

## Validation

perf_tour.sh --mode=gpu --preset=laptop, RAN line before and after; the HUD smokes in quick_gate.

## Decisions and evidence

Laptop asked for its own ticket on 2026-12-07 20:42 so it is not lost behind FIX.991 (foliage bounds readback).
Tour runs: storage/perf/tour/runs/ (arch, labels standins-*/perf3-14a-*).

## Handoff / resume

Updated: 2026-12-07 CET
Commit: none
Implemented: nothing yet
Validation: none
Next action: read where hud.action_buttons and hud.target_bar open their scopes and what they rebuild per frame
Blockers / unverified: whether the time is the HUD's own or a slow frame charged to it (the laptop notes owners= can charge whole frames)

### 2026-12-08: handed back (arch worker winds down)

Filed only, nothing worked on. Unowned; next action as its Goal says, measured on a tour's RAN line.
