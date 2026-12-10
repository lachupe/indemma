---
id: "FIX.1019"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
---

# FIX.1019 — Ceilings on the new bake: a read rise is not drawn under the room above's cap, and ceilings hang over openings onto nothing (34285, 37246)
## Goal and scope

A room whose reading gives its ceiling a rise is drawn flat when the room over it caps it at or near its own floor, and in two cave rounds a ceiling hangs over an open side onto nothing and one room shows no ceiling when the player looks up.

Found by ceilings_smoke on the first bake after the edges port (the new bake). State of the test: parked on hunt/integ for the huntbake landing (the user, 2026-12-09: "Disable, land"); `# tier: parked`, run by name.

Failing checks (verbatim from the sources):

- `Room 18858's ceiling rises 4.0 as said (the reading, cap -0.0): lift 0.55 and rise 0.0  (14 rooms, caps -0.0, 2.45, 2.95)`
- `Round 34285 no ceiling hangs over an opening onto nothing: 34314 side 1`
- `Round 37246 no ceiling hangs over an opening onto nothing: 38941 side 2, 37217 side 1`
- `Round 37246 looking up always shows a ceiling: 37349`

17 checks red on the new bake (solo run, the map opened as the game opens it).

Real fault or stale test: A real fault on the new bake. The test's own part (made-up maps, the real loader) is already fixed on hunt/integ.

Suspected cause (from the sources, not proven): a room's ceiling is capped by the room over it at or near its own floor (cap -0.0), so the read rise loses to the cap; cave rooms round 37246/37367 have floors that differ across an open side (the same rooms are red in sloping_runs on the older trial bake). Caves or heights lane.

Related: FIX.787 (hall crowns and shell rounds of the same test, round 37246), FIX.426 (open neighbours' ceilings), FIX.974 (the cave shell's edge heights).

Capture rooms: 18858, 34285, 34314, 37246, 38941, 37217, 37349

Fact and owner: not looked up (filed from the test triage); the fixing branch names it with `tools/facts.py who`.

## Acceptance

- ceilings_smoke is green on the current bake and back in its tier in tests/tiers.txt (un-parked; no check removed to get there without a reason in this record).
- The rooms of the `Capture rooms:` line look right in the game.

## Validation

Run ceilings_smoke by name on the current bake (map tier); the quick gate of the fixing branch.

## Decisions and evidence

- Sources: `<storage>/tmp/hunt/integ/after-bake/PARKED.md` and `TRIAGE.md` (2026-12-09, the huntbake landing; solo logs in `after-bake/solo/*.map.log`).
- Filed 2026-12-09 by the Bug Fixes session from the after-bake triage; nothing was run for this record.

## Diagnosis (2026-12-09, the after-bake worker)

- Class C for the 14 "a ceiling rises as its lift says" lines: the test took the cap minus the LIFTED edge, counting the lift twice (tests/ceilings_smoke.gd, the limit line). Done: the limit is cap - (edge - lift). The test has not been run again after the change (parked tier).
- Left, not looked at: the hanging and void lines of rooms 34285 (side 1 of 34314), 37246 (side 2 of 38941, side 1 of 37217; void 37349). 34285 is the room over 38943, whose way down stands outside its room on this bake (FIX.1032), which may be the same fault.

## Handoff / resume

Updated: 2026-12-09 Europe/Riga
Commit: none
Implemented: nothing
Validation: none
Next action: one look at the named rooms, then fix the cause or the check
Blockers / unverified: the suspected cause is the triage's reading, not proven
