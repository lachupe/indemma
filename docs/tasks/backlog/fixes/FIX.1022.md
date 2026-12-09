---
id: "FIX.1022"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
---

# FIX.1022 — Ways over the ground: the plan is empty on a map the game loaded, so the way up climbs nothing (14975 up to 116235, 108025/109181)
## Goal and scope

For two pairs of rooms joined by a way up over the ground, the ground-way plan is empty and the rise is 0 on a map loaded as the game loads it; the lower end's way is drawn as the default. A made-up case (a room over the lower room) gets no side passage.

Found by way_placement_smoke on the first bake after the edges port (the new bake). State of the test: parked on hunt/integ for the huntbake landing (the user, 2026-12-09: "Disable, land"); `# tier: parked`, run by name.

Failing checks (verbatim from the sources):

- (14975) up to (116235) is one way over the ground ...: none
- `and it climbs the gap, 9.10 at least: rise 0.00`
- (the same two for 108025/109181)
- `the lower end's way up is drawn there ...: default / default`
- (made-up) a room over the lower room leaves the pair a side passage: none

new bake, solo run on hunt/integ; its three made-up maps are baked now (2 of 3 made-up reds gone).

Real fault or stale test: Mostly a stale test after the edges port (it asks the bake's planner on a game-loaded map); whether the two real ways are drawn wrong in the game is not shown yet and needs one look at 14975 and 108025.

Suspected cause (from the sources, not proven): the test asks GroundWays.plan(layout, lower, upper) and RoomLayout.resolve() on a map the game loaded: the plan is empty and catalogue.field(id, "name") is empty too, so the game-loaded catalogue no longer carries what the planner reads. The made-up 170/171 case sets WayRules.shell_rooms by hand, which BakedFixture.ways() (bake_ways) does not read. Needs a port to WayRecords rows (ways lane / edges port).

Related: FIX.795 (one record per way up or down, decided once in the bake) is the umbrella of the way records this test must read; FIX.906 names the same test.

Capture rooms: 14975, 116235, 108025, 109181

Fact and owner: not looked up (filed from the test triage); the fixing branch names it with `tools/facts.py who`.

## Acceptance

- way_placement_smoke is green on the current bake and back in its tier in tests/tiers.txt (un-parked; no check removed to get there without a reason in this record).
- The record says which it was: a fault of the game (fixed in the bake or the game) or a stale check (rewritten for the baked readers).
- The rooms of the `Capture rooms:` line look right in the game.

## Validation

Run way_placement_smoke by name on the current bake (map tier); the quick gate of the fixing branch.

## Decisions and evidence

- Sources: `<storage>/tmp/hunt/integ/after-bake/PARKED.md` and `TRIAGE.md` (2026-12-09, the huntbake landing; solo logs in `after-bake/solo/*.map.log`).
- Filed 2026-12-09 by the Bug Fixes session from the after-bake triage; nothing was run for this record.

## Handoff / resume

Updated: 2026-12-09 Europe/Riga
Commit: none
Implemented: nothing
Validation: none
Next action: one look at the named rooms, then fix the cause or the check
Blockers / unverified: the suspected cause is the triage's reading, not proven
