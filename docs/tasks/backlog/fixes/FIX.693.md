---
id: "FIX.693"
kind: "fix"
status: "needs-verification"
priority: "P2"
area: "hud/style"
renamed_from: []
owner: "unassigned"
stage: "shots"
stage_note: "landed 2026-11-29; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply"
---

# FIX.693 — The window close x slightly bigger everywhere
## Goal and scope

The user, 2026-11-29: "I'd make the close button slightly bigger everywhere though."

There is one close "×" for every window head and card corner: `HudStyle.close_button()` (src/runtime/hud/hud_style.gd:92).
It draws the glyph at BODY_SIZE (12) inside a HIT x HIT (24) hit area (FIX.452). Make both a step larger in that one
place: the glyph at WINDOW_SIZE (16) and a 28 px hit area, as named constants. Every window and card follows.
Callers that pass their own size are checked, so none stays small.

## Acceptance

- Every window's and card's "×" draws at the new size. A rule test finds no close button under it.
- No window head grows taller than its title row needs: check the pictures.

## Validation

hud_palette_smoke or the click-target rule test (FIX.452), off-screen pictures of Settings, the sheet, room details
and a thing card, then quick_gate. No bake.

## Decisions and evidence

- The user, 2026-11-29 (above).

## Handoff / resume

Updated: 2026-11-29 (local)
Commit: see the branch head fix/close-button
Implemented: HudStyle.close_button() draws the x at CLOSE_SIZE (= WINDOW_SIZE, 16) in a CLOSE_HIT (28) square; its size parameter is deleted, so the three callers that passed BODY_SIZE or SMALL_SIZE (examine_popup, mob_panel, zone_card) and window_head() all get the one size; HIT is unchanged. hud_targets_smoke checks a fresh close button and every visible x in the HUD. tools/hud_capture.gd --settings also takes the examine popup.
Validation: hud_targets_smoke passes; before/after pictures in ~/mume/storage/fix693/{before,after} (Settings, sheet, room details, mob panel, examine popup). Window heads grow 4 px (title row 24 -> the 28 px target); nothing else moves. Gate: see handover.
Next action: verifier looks at the pictures; the user may prefer a 28x24 target if the 4 px head growth matters.
Blockers / unverified: none
