---
id: "FIX.467"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
stage: "shots"
branch: "fix/ui-batch-1129"
stage_note: "landed 2026-11-29; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply"
---

# FIX.467 — Room details window covers the room panel lines
## Goal and scope

The room details window (Details icon at the end of the room name) placed itself beside the card and then clamped its left edge to `screen.x - width`: at 1280 px with the room panel at its standard share (31 %, ends ~397 px) and the 880 px default width it slid to x 400, over the right end of the card's lines. Rule: no window covers the room info panel (large map excepted; the user, 2026-10-16 and 2026-11-12). Evidence: `storage-notes/live-checks-2026-11-12/27-room-details-dev-off.png` (arch).
Files: src/runtime/hud/window_place.gd, room_details_window.gd, zone_card.gd, tests/window_region_smoke.gd.

## Acceptance

- The room details window and the Zone card never meet the room panel at any screen or card width: they narrow (not below their least size) and, where even that does not fit, run off the screen's edge instead.
- One placing function for the windows that stand beside the card: `WindowPlace.beside_rect()`.

## Validation

tests/window_region_smoke.gd: beside_rect() over a grid of card and window sizes; the room details window opened as the Details icon opens it at 1280x800 and 1920x1080, room share 0.31 and 0.45, clear of the card (the 0.31 case at 1280 is the shot's).

## Decisions and evidence

- Class removed at its source: the two self-placing "beside the card" windows share `WindowPlace.beside_rect()`, whose rule test forbids any overlap; the old clamp-left code is gone from both.

## Handoff / resume

Updated: 2026-11-12, ThinkPad live-windows worker
Commit: branch fix/live-windows-1112
Implemented: see Acceptance
Validation: quick_gate + handover_check on arch (see the PLEASE LAND line)
Next action: land; next live check confirms it in the game
Blockers / unverified: no live re-check (no live tests in this package)

### 2026-11-29: covered on main (ui-batch-1129)

Checked against main: room_details_window.gd and zone_card.gd place themselves with `WindowPlace.beside_rect()`
(landed 6960254d8), whose rule test in tests/window_region_smoke.gd forbids any overlap with the card. Off-screen
picture at 1280x800 with a long description in the card: the details window starts right of the card's end
(storage/ui-batch-1129/FIX.467-room-details.png). No code change.
Closed 2026-11-29 on the user's word ("Close the records"). Landed 89ffa12cb (fix/ui-batch-1129); evidence in this record's handoff and storage/ui-batch-1129/; its named smokes pass on main 751b0fca4.
