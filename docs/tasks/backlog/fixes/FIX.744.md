---
id: "FIX.744"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-12-01"
---

# FIX.744 — exit_lines_smoke red on main: a SCRIPT ERROR in MapCatalogue._field_body on a room id the catalogue lacks
## Goal and scope

Found by the UI fixes session (2026-11-30): tests/exit_lines_smoke.gd fails on main (4c84f5f24) with two SCRIPT ERRORs,
"Invalid access to property or key of type 'String' on a base object of type 'Dictionary[String, Dictionary]'", at
MapCatalogue._field_body (src/shared/map/map_catalogue.gd:643, `rooms[id]["fields"]`): the smoke asks a field of a room
id the catalogue does not hold.

Suspected cause, not verified: rooms keyed by MUME's server id alone since cc56c2827 (11-29 14:32, ADR 0169), the
smoke still naming a room by an id that is no longer a key. _field_body() also has no guard for an unknown id, where
its callers may expect the fallback.

Owned: tests/exit_lines_smoke.gd, and src/shared/map/map_catalogue.gd if an unknown id should give the fallback.

## Acceptance

- exit_lines_smoke passes with no SCRIPT ERROR.

## Validation

exit_lines_smoke; quick_gate.

## Decisions and evidence

Whether field() should answer the fallback for an unknown id is the map owner's call.

## Handoff / resume

Updated: 2026-11-30 CET
Commit: none (ticket only)
Implemented: nothing
Validation: red on main 4c84f5f24 (arch, 2026-11-30)
Next action: find the id the smoke asks for; fix the smoke or guard _field_body()
Blockers / unverified: the first bad commit is not bisected
