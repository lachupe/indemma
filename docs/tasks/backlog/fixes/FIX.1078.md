---
id: "FIX.1078"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "93154f2ac247 2026-12-11"
stage: "shots"
stage_note: "landed 2026-12-11; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply"
---

# FIX.1078 — The hover card never comes: the room details window's host stays visible on the overlay layer
## Goal and scope

thing_card_smoke "and the hover card may come again" is red on main since pkg25. A bisect along main's first
parents (0758a13196 green in the 12-09 verifier run .. ab0840cb51) names b84c3f0fc0, the merge of fix/920-window-front.
FIX.920 moved the room details window from its own CanvasLayer into `details_host`, a full-screen Control added to the
HUD overlay layer, and kept that host visible whenever the info bar is. HoverCard.window_open() counts any visible
sibling on its layer as an open window, so the hover card never showed in the game either.

Fact and owner: hud.window_hosts (a window's host is visible exactly while its window is; window_place.gd take() and
info_bar.gd now both follow it).

## Acceptance

- The details host is visible only while the details window is open and the info bar is in view.
- thing_card_smoke, window_front_smoke and room_window_interaction_smoke pass.

## Validation

The three smokes passed (101 s); quick_gate on the branch.

## Decisions and evidence

Bisect logs: the tc-b2 run folders in the storage scratch.

## Handoff / resume

Updated: 2026-12-11 CET
Commit: fix/hover-card-details-host
Implemented: info_bar.gd _show_details_host() follows details.visible and the bar's own visibility.
Validation: see above.
Next action: land.
Blockers / unverified: none

## Closed 2026-12-11

Closed on the user's order of 2026-12-11: a landed commit carries the Fixes: trailer (93154f2ac2 2026-12-11 The room details host is visible only while its window is open); not re-verified by picture.
