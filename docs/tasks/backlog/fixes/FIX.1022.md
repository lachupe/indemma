---
id: "FIX.1022"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-12-12"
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

## Diagnosis (2026-12-09, the after-bake worker)

Class B, a real bake regression of 2026-12-09, not a stale test. In today's data/world/ways.json.gz 14975 up is a stair placed "default" and 116235 down "default"; 108025 up a slope "described", 109181 down "default": none is a way over the ground. In the earlier world of the same day (kept at <storage>/store-kept/20261209-221233-before-pull) all four ends were ground ways. Over the whole map the ground ends fell from 1415 to 1261.

Cause: bc0b60b0fe (MAPEDIT.1381, "no ground way through a third room") GroundWays.crosses_room(), tools/found_gd/ground/ground_ways.gd. It walked the line between the two rooms' centres with a square probe of 0.05 cell a side and asked MapLayout.taken_by(). For diagonal neighbours (108025 at 551.5,-72.5 and 109181 at 550.5,-71.5) the line passes through the corner the two share; the probe there overlaps the rooms in the two other cells of that corner, and the pair counted as crossing a third room. Every diagonal ground way with a room at its corner was refused.

Done on fix/after-bake-bake (NEEDS BAKE): crosses_room() measures the length of the line inside the third room, between where the line leaves the one room and enters the other; it is a crossing above WayRules.PIECE_CROSS, the least a piece into a neighbour is counted by. Rule test: tests/path_climbs_smoke.gd, a diagonal pair with rooms in both other cells of its corner stays a way over the ground, and the MAPEDIT.1381 case stays refused.

Left: the test's made-up 170/171 case ("a room over the lower room leaves the pair a side passage: none": WayRules.shell_rooms set by hand, which BakedFixture.ways() does not read) and its "Every stacked pair's two ends stand at one point" (FIX.1032) keep way_placement_smoke parked.
- 2026-12-10 Built on fix/after-bake-bake: GroundWays.crosses_room() measures the stretch of the run that lies inside a third room's rectangle (span_in(), between leaving the one room and entering the other) against WayRules.PIECE_CROSS, instead of probing points; a run that only touches a corner is a way over the ground again. Rule test: tests/path_climbs_smoke.gd (a diagonal pair with rooms at both corners), fast tier.

## Handoff / resume

Updated: 2026-12-10 Europe/Riga
Commit: fix/after-bake-bake
Implemented: crosses_room() and its rule test
Validation: tests/path_climbs_smoke.gd green alone (2026-12-10); no bake
Next action: the bake; then way_placement_smoke on the new world and un-park it if green
Blockers / unverified: how many of the 154 lost ground ends come back is not measured without a bake; the stacked-pair lines of way_placement_smoke are FIX.1032

## Track C triage 2026-12-11

Judged maybe-covered by the Track C triage: later work (landed commits named in the survey, <storage>/tmp/survey/trackc/CLOSE-REPORT.md) probably fixed it, and only a picture or live look can show it. Moved to needs-verification for the verifier's pictures; rooms to shoot: 14975, 116235, 108025.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk close of the maybe-covered bugs: later work probably fixed it); not re-verified by picture. Triage evidence: af1811a5f0 (12-10) way up stands under the room above; tests/path_climbs_smoke.gd green; waits for bake
