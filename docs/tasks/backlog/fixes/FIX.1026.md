---
id: "FIX.1026"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
---

# FIX.1026 — The room dossier shows no Props in its Developer section
## Goal and scope

The dossier of a room lists its props under Developer; on the first bake of the edges switch the section Props is missing.

Found by room_dossier_smoke on the first bake after the edges port (the new bake). State of the test: parked on main in tests/tiers.txt (the user, 2026-12-09: "Disable, land"): "red on the first bake of the edges switch; the Developer section Props is missing from the dossier".

Failing checks (verbatim from the sources):

- `the Developer section Props is missing from the dossier  (the reason line in tests/tiers.txt; the check's own line is in the m3-map log)`

red on the new bake with main's code (m3-map); green in the solo run of hunt/integ.

Real fault or stale test: A stale test after the edges port, by the triage (class a: its made-up map was never baked; "FIXED: made-up map baked" on hunt/integ). No fault of the game is shown; confirm on a real room's dossier once.

Suspected cause (from the sources, not proven): the test's made-up map is built in code and not baked, so the baked looks the dossier reads hold no props.

Related: none found.

Fact and owner: not looked up (filed from the test triage); the fixing branch names it with `tools/facts.py who`.

## Acceptance

- room_dossier_smoke is green on the current bake and back in its tier in tests/tiers.txt (un-parked; no check removed to get there without a reason in this record).

## Validation

Run room_dossier_smoke by name on the current bake (map tier); the quick gate of the fixing branch.

## Decisions and evidence

- Sources: `<storage>/tmp/hunt/integ/after-bake/PARKED.md` and `TRIAGE.md` (2026-12-09, the huntbake landing; solo logs in `after-bake/solo/*.map.log`).
- Filed 2026-12-09 by the Bug Fixes session from the after-bake triage; nothing was run for this record.

## Handoff / resume

Updated: 2026-12-09 Europe/Riga
Commit: none
Implemented: nothing
Validation: none
Next action: port the test to the baked readers
Blockers / unverified: the suspected cause is the triage's reading, not proven
