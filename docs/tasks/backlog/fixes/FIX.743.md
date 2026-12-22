---
id: "FIX.743"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-11-30"
---

# FIX.743 — input_routing_smoke red on main: the quiet level request waits for the FIX.714 gate the test never opens
## Goal and scope

Found by the UI fixes session (2026-11-30): tests/input_routing_smoke.gd fails on main (4c84f5f24): "entering the game
sends the level request once, as a quiet command: []", "a second session state while playing asks nothing more, and
nothing is typed", "back in the game after the quit it asks again, quietly: []".

Likely cause, the same as FIX.741 (log_off_smoke): FIX.714 (99de4ca04) puts every automatic command, the level
request's quiet `info MMXP` read among them, behind SessionGate.auto_wait(): a known room and its people, the vitals,
an answered command and five quiet seconds. The smoke never opens that gate, so the request is held. First main commit
with the gate: 5174597b3 (11-30 05:32). Not verified by a bisect.

Owned: tests/input_routing_smoke.gd.

## Acceptance

- input_routing_smoke passes: the gate opened as tests/log_off_smoke.gd opens it (FIX.741: Char.Vitals, Room.Info and
  Room.Chars.Set fed, commands counted as answered, the gate clock moved past the quiet seconds).

## Validation

input_routing_smoke; quick_gate.

## Decisions and evidence

The game is unchanged: FIX.714's rule stands (the user, 2026-11-29).

## Handoff / resume

Updated: 2026-11-30 CET
Commit: landed as 99f37385c
Implemented: tests/input_routing_smoke.gd opens the FIX.714 gate (commands counted as answered, the gate clock moved past the quiet seconds, the people and vitals fed again after the quit)
Validation: input_routing_smoke; quick_gate (passed)
Next action: none
Blockers / unverified: none
