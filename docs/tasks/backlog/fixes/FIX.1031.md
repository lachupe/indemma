---
id: "FIX.1031"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
---

# FIX.1031 — The layout loader's reference copy in its test is out of step: no place_people meta, and no room reads as a bridge deck
## Goal and scope

The test that holds the layout loader to a reference copy no longer compares like with like.

Found by layout_pipeline_smoke on the first bake after the edges port (the new bake). State of the test: parked on hunt/integ for the huntbake landing (the user, 2026-12-09: "Disable, land"); `# tier: parked`, run by name.

Failing checks (verbatim from the sources):

- `the loader and the reference copy set the same catalogue metas: [.., place_people, cave_shells] vs [.., cave_shells]`
- `the map has bridges set at their banks`
- `the fingerprints of the two are equal`

3 checks red on the new bake (solo).

Real fault or stale test: A stale test after the edges port and the people lane; no fault of the game is shown.

Suspected cause (from the sources, not proven): the test keeps a reference copy of LayoutPipeline.load(); the loader now sets the place_people meta (bake/rooms/place_people.gd) and the copy does not; no room reads as a bridge deck in the laid layout any more (decks are baked rows, grounds `dk`), so the deck sample is empty.

Related: PERF.58 (the same test's memory).

Fact and owner: not looked up (filed from the test triage); the fixing branch names it with `tools/facts.py who`.

## Acceptance

- layout_pipeline_smoke is green on the current bake and back in its tier in tests/tiers.txt (un-parked; no check removed to get there without a reason in this record).

## Validation

Run layout_pipeline_smoke by name on the current bake (map tier); the quick gate of the fixing branch.

## Decisions and evidence

- Sources: `<storage>/tmp/hunt/integ/after-bake/PARKED.md` and `TRIAGE.md` (2026-12-09, the huntbake landing; solo logs in `after-bake/solo/*.map.log`).
- Filed 2026-12-09 by the Bug Fixes session from the after-bake triage; nothing was run for this record.
- 2026-12-10, branch fix/baked-fixture: the three red checks are removed, with the reference copy they compared against. Reason: the copy was a second LayoutPipeline.load() kept in the test, so every new loader step turned it red without any fault (the place_people meta), and "the map has bridges set at their banks" asserted map state (principle 2). What guards the loader stays: two loads agree, the serial and the parallel load agree byte for byte, relayout, ways ahead, the memo owner. Green run alone (471 s).

## Handoff / resume

Updated: 2026-12-09 Europe/Riga
Commit: none
Implemented: nothing
Validation: none
Next action: port the test to the baked readers
Blockers / unverified: the suspected cause is the triage's reading, not proven
