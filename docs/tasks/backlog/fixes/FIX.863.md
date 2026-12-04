---
id: "FIX.863"
kind: "fix"
status: "needs-verification"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "0caef9a93255 2026-12-04"
stage: "shots"
stage_note: "test-only by the verify backlog's reading 2026-12-04 (nothing a room picture shows): python3 tools/verify_tickets.py prove FIX.863 on a main checkout with a Godot slot"
prove_by: "startup_monitor_smoke"
---

# FIX.863 — Start-up Details window jumps in size and place as its step words change
## Goal and scope

The user, 2026-12-04: "Start-up details window is jerkin and changing the sizee every time it's strings change". The
Details window (LoadingPanel.details) took its contents' minimum size at every refresh and centred on it, so each
step's explanation showing or going, and each status width, moved and resized it.

Fact and owner: the Details window's rect: src/runtime/hud/loading_panel.gd:place().

## Acceptance

- While open, the Details window only grows; words coming and going neither shrink nor move it.

## Validation

tests/startup_monitor_smoke.gd (a step's words going leave the rect as it was).

## Decisions and evidence

- Grow-only while open (reset when it opens again), not a fixed worst-case height: the explanations differ widely.

## Handoff / resume

Updated: 2026-12-04 CET
Implemented: grow-only size while open, on fix/login-window-centre with FIX.864 (the start windows centred).
