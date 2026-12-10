---
id: "FIX.1024"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
---

# FIX.1024 — Two ways on the real map point the wrong way at their ends (aim_bad 2, ruled 0)
## Goal and scope

The ratchet of the ways' ends on the real map allows no way aimed more than 30 degrees off its other end; the new bake has two.

Found by ways_ends_smoke on the first bake after the edges port (the new bake). State of the test: not parked: red in the coordinator's own map-tier run (m3-map) on the new bake, not analysed.

Failing checks (verbatim from the sources):

- `aim_bad in the sample: 2 (ruled 0)`

1 check red on the new bake (m3-map).

Real fault or stale test: Taken as a real fault on the new bake (a ratchet on the real map, no fixture involved); not analysed, the two ways are not named yet.

Suspected cause (from the sources, not proven): none in the sources (ways lane). First step: run the test by name and read the two pairs from its log.

Related: FIX.383 (rewrite of the map-pinning tests, names ways_ends), FIX.795 (way records).

Fact and owner: not looked up (filed from the test triage); the fixing branch names it with `tools/facts.py who`.

## Acceptance

- ways_ends_smoke is green on the current bake and back in its tier in tests/tiers.txt (un-parked; no check removed to get there without a reason in this record).

## Validation

Run ways_ends_smoke by name on the current bake (map tier); the quick gate of the fixing branch.

## Decisions and evidence

- Sources: `<storage>/tmp/hunt/integ/after-bake/PARKED.md` and `TRIAGE.md` (2026-12-09, the huntbake landing; solo logs in `after-bake/solo/*.map.log`).
- Filed 2026-12-09 by the Bug Fixes session from the after-bake triage; nothing was run for this record.

## Diagnosis (2026-12-09, the after-bake worker)

Class B (bake side), one pair, not fixed. aim_bad 2 is the two ends of one way: 8413 up and 8416 down, a ladder placed by the ground. Its record in data/world/ways.json.gz has the ground way's ends a = (7453.0, 27.67, 1011.32) and b = (7458.02, 32.52, 1004.46): the piece runs 36 degrees off the line between the two rooms' middles (tests/ways_ends_smoke.gd AIM_DEGREES). The ends come from GroundWays.end_of() and aside_of() in bake/ground/ground_ways.gd; which of them turned this pair is not found yet (it needs the planner run on that pair, the ways lane's). The check is a rule (a way points at the room it leads to), the count's "ruled 0" is its ratchet and stays.

## Handoff / resume

Updated: 2026-12-09 Europe/Riga
Commit: none
Implemented: nothing
Validation: none
Next action: run the test by name and read the failing lines
Blockers / unverified: the suspected cause is the triage's reading, not proven
