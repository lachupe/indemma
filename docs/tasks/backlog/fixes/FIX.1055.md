---
id: "FIX.1055"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "43d1df46fa6b 2026-12-10"
proven: "26e6b84f4c7c 2026-12-10 input_routing_smoke"
closed: "2026-12-10"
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

## Decisions and evidence

Cause of the four focus reds: FIX.1017 (2026-12-10) bound R to reply and F to flee in the shipped keys; retired_keys()
still pressed F and R as keys bound to nothing, so R opened the reply prompt and its Whom field took Tab and Enter.
The test now asks the resolver which of F, R, H, C and Tab are unbound in play and presses only those, so a later
binding cannot make it stale. The stale lay([], "classic") lays shipped_include("keys-classic").

## Handoff / resume

Updated: 2026-12-10 CET
Commit: fix/map-reds-1210
Implemented: retired_keys asks the resolver; classic keys as an include
Validation: input_routing_smoke green alone (2026-12-10)
Next action: hand over with the batch.
Blockers / unverified: none
