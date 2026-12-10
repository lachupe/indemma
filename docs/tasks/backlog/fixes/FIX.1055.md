---
id: "FIX.1055"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
---

# FIX.1055 — input_routing_smoke red on main: calls InputBindings.lay([], "classic") after FEAT.575 dropped the preset; four focus checks fail before it
## Goal and scope

tests/input_routing_smoke.gd (map tier) is red on clean main 75750d31f8 (2026-12-10): a SCRIPT ERROR "Invalid call to
function 'lay' in base InputBindings. Expected 1 argument(s)" at `app.hud.bindings.lay([], "classic")` (line 585):
FEAT.575 (config tree, one resolver) took the preset argument out of lay(); presets are includes now
(CommandRunner.take_preset -> #include keys-NAME). Before it, four checks fail: "and Tab gives focus to no control",
"Enter brings the caret back", "a field can hold focus without edit mode", "and Enter restores edit mode in that state".

Fact and owner: input bindings -> InputBindings (FEAT.575 resolver); focus/edit mode -> the input router.

## Acceptance

- The test lays the classic keys the way the game does (an include) and the focus rules hold; input_routing_smoke green.

## Validation

input_routing_smoke; quick_gate.

## Handoff / resume

Updated: 2026-12-10 CET
Commit: none
Implemented: nothing
Validation: red on main: <storage>/tmp/hunt/main1/input_routing_smoke.log
Next action: read the four focus failures first (they come before the stale call).
Blockers / unverified: none
