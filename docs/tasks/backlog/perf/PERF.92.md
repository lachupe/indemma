---
id: "PERF.92"
kind: "perf"
status: "open"
priority: "P2"
area: "perf"
renamed_from: []
owner: "unassigned"
---

# PERF.92 — The other HUD pieces repaint on change through HudInputs: no HUD _process but HudInputs
## Goal and scope

FIX.993 made the HUD's rule one mechanism: HudInputs (src/runtime/hud/hud_inputs.gd) marks a piece dirty from its inputs'
signals and the few O(1) facts without one, and the piece repaints at most once a frame, only when dirty (the user,
2026-12-10: "Shall we build sort of dirty flags?"). The action buttons and the fight line moved onto it. Every other piece
of src/runtime/hud/ that still has its own `_process` moves onto it too, each piece's `known` line in the facts row
`hud.repaint` deleted as it goes, until no HUD file but hud_inputs.gd has a `_process`.

Fact and owner: hud.repaint, owner src/runtime/hud/hud_inputs.gd

## Acceptance

- The `known` list of hud.repaint's forbid is empty; nothing on the HUD changes in look or behaviour.

## Validation

tests/hud_on_change_smoke.gd extended to each piece moved; quick_gate; a laptop-preset tour with no hud.* owner but
hud.inputs-style scopes.

## Decisions and evidence

Filed by the FIX.993 worker 2026-12-10. Their costs were each under 0.15 ms a long frame in the archalpha laptop tour,
so they were left for this ticket.

## Handoff / resume

Updated: 2026-12-10 CET
Commit: none
Implemented: nothing yet
Validation: none
Next action: move the pieces in hud.repaint's known list onto HudInputs, cheapest first
Blockers / unverified: none
