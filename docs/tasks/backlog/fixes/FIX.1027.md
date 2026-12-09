---
id: "FIX.1027"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
---

# FIX.1027 — A place's words (a hollow in a tree, a small hut) give it no front
## Goal and scope

A place whose words name what it is gets the matching front; on the first bake of the edges switch the made-up places get none.

Found by place_fronts_smoke on the first bake after the edges port (the new bake). State of the test: parked on main in tests/tiers.txt (the user, 2026-12-09: "Disable, land"): "red on the first bake of the edges switch; a place's words (a hollow in a tree, a small hut) give no front".

Failing checks (verbatim from the sources):

- `a place's words (a hollow in a tree, a small hut) give no front  (the reason line in tests/tiers.txt; the check's own line is in the m3-map log)`

red on the new bake with main's code (m3-map); green in the solo run of hunt/integ.

Real fault or stale test: A stale test after the edges port, by the triage (class a: its made-up places were never baked; "FIXED: made-up places baked" on hunt/integ). No fault of the game is shown.

Suspected cause (from the sources, not proven): the test's made-up places are built in code and not baked, so no front is decided for them.

Related: FEAT.144 (the test's home), FIX.595 (another red of the same test: a cave front's empty frame).

Fact and owner: not looked up (filed from the test triage); the fixing branch names it with `tools/facts.py who`.

## Acceptance

- place_fronts_smoke is green on the current bake and back in its tier in tests/tiers.txt (un-parked; no check removed to get there without a reason in this record).

## Validation

Run place_fronts_smoke by name on the current bake (map tier); the quick gate of the fixing branch.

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
