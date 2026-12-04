---
id: "FIX.864"
kind: "fix"
status: "needs-verification"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "0caef9a93255 2026-12-04"
stage: "shots"
stage_note: "test-only by the verify backlog's reading 2026-12-04 (nothing a room picture shows): python3 tools/verify_tickets.py prove FIX.864 on a main checkout with a Godot slot"
prove_by: "startup_in_game_smoke"
---

# FIX.864 — Before login the start windows stand right of the middle: the hidden player's frame still takes the left of the window area
## Goal and scope

The user, 2026-12-04, with a picture of the start screen: "On login the window is not in the middle". Hud.window_left()
counted the player's frame by its own `visible`, which stays true while MapGate hides the base layer before a character
is in; ADR 0235's window area so started right of an unseen frame and the start windows stood right of centre.

Fact and owner: the window area's left edge: Hud.window_left() (ADR 0235).

## Acceptance

- Before login window_left() is 0 and the start windows stand in the middle across; in play, right of the frame as before.

## Validation

tests/startup_in_game_smoke.gd.

## Decisions and evidence

- window_left() reads is_visible_in_tree() for the frame and the left panels: what shows, not each part's own flag.

## Handoff / resume

Updated: 2026-12-04 CET
