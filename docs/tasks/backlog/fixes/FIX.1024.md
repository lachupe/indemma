---
id: "FIX.1024"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "dbfbb860bea3 2026-12-18"
requests: []
dropped_requests: ["FIX.795", "e0fd7808c8cf245a9ca3bfb38bb7e9c2", "3925be6ecc236f9aabc01ba5dfaaca13", "e9451e932eb7d7e928cb48a6c2714c34", "5c88f053f3fc4794da95432597304f9a", "4ad587c2ed0017f777df79cb4b65fe29", "c44b79f8b34377b1386d708d722aef56", "0519b5c828b94f9ce95bf83ab9c8594e", "bfd96b2fce2929586317050f92b83700", "dbdede51c5e55b3a5f5d7d8ae894a0fc", "d09a279d1c0deb157eab54bb755dccbc", "1079f41023c977bc8387ff3fa70a82e1"]
user_word: {"quote": "Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets.", "day": "2026-12-28", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-29"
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

Class B (bake side), one pair, not fixed. aim_bad 2 is the two ends of one way: 8413 up and 8416 down, a ladder placed by the ground. Its record in data/world/ways.json.gz has the ground way's ends a = (7453.0, 27.67, 1011.32) and b = (7458.02, 32.52, 1004.46): the piece runs 36 degrees off the line between the two rooms' middles (tests/ways_ends_smoke.gd AIM_DEGREES). The ends come from GroundWays.end_of() and aside_of() in tools/found_gd/ground/ground_ways.gd; which of them turned this pair is not found yet (it needs the planner run on that pair, the ways lane's). The check is a rule (a way points at the room it leads to), the count's "ruled 0" is its ratchet and stays.

## Cause and fix (2026-12-11, the laptop worker)

Cause: GroundHeight.edge_point() cast its ray from the plate's centre (`plate.c`), not from the room's middle. 8413 and 8416 are stacked, one cell wide, their middles on one x; their plates' centres lie 3 units either side of it, so the two ends (x 7453.0 and 7459.0) ran 36 degrees off the middle-to-middle line. It was not side_toward() (side 1 and 3, right for a pair stacked in y) nor aside_of().

Fix at the owner: with a target, edge_point() takes the point on the line from the room's middle to the target's middle, as far as the rect and the plate's rim allow (rim_reach_along()); with no target it is as before. Both ends of the pair now stand on x 7456.0. A planner census over every up/down exit of the map: 1332 ways, none over 30 degrees (worst 22). Fact row way.end_point added.

NEEDS BAKE: ways_ends_smoke reads the recorded ways (data/world/ways.json.gz), which hold the old ends; it stays red (aim_bad 2, and ends_bad where the recorded ends differ from the planner's) until the package's bake regenerates them. Red on origin/main: aim_bad 2 (ruled 0); on this branch before the bake the same 2 plus the stale-record ends_bad.

## Check 2026-12-17

Verdict: done. The fix (GroundHeight.edge_point() along the middle-to-middle line, fact row way.end_point) is on
main, and ways_ends_smoke is green by name on the 12-17 bake (main bbc42442a4, 13366101c3, 9a80923a78). Nothing left.

## Handoff / resume

Updated: 2026-12-11 Europe/Riga
Commit: branch fix/1024-ways-ends
Implemented: GroundHeight.edge_point() aims along the room-middle line; fact row way.end_point
Validation: planner census 0 of 1332 ways over 30 degrees; ways_ends_smoke needs the new bake
Next action: the coordinator lands it in a package with a bake, then runs ways_ends_smoke by name
Blockers / unverified: green smoke only after the bake; other ground-way smokes not yet rerun on the new bake

## Verification 2026-12-19: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> needs a room to check: the two ways that point the wrong way at their ends are visible on the map but are not named and were not pictured

Look at: the two ways ways_ends_smoke names on the new bake, each from its end at eye height

Pictures:

## Refresh 2026-12-22

Landed 2026-12-11 and 2026-12-12: bbc42442a4, 13366101c3, 9a80923a78. The section "Check 2026-12-17" holds the green smoke on the baked map; "after the bake" in the handoff is over. Open: an independent review and the named check (tests/ways_ends_smoke.gd).

## Request link 2026-12-22

found by ways_ends_smoke after a bake; FIX.795 is named as related only (requests none. dropped FIX.795, which held camera unclear: the text of FIX.795 names request e0fd7808c8cf245a9ca3bfb38bb7e9c2, request 3925be6ecc236f9aabc01ba5dfaaca13, request e9451e932eb7d7e928cb48a6c2714c34, request 5c88f053f3fc4794da95432597304f9a, request 4ad587c2ed0017f777df79cb4b65fe29, request c44b79f8b34377b1386d708d722aef56, request 0519b5c828b94f9ce95bf83ab9c8594e, request bfd96b2fce2929586317050f92b83700, request dbdede51c5e55b3a5f5d7d8ae894a0fc, request d09a279d1c0deb157eab54bb755dccbc, request 1079f41023c977bc8387ff3fa70a82e1; say whose request it is with task_index.py set FIX.795 --request=ID, or --drop-request=ID --note=WHY where it is only quoted)

## Request link 2026-12-22

these requests belong to FIX.795; only the note of the first drop brought their ids into this record (requests none. dropped e0fd7808c8cf245a9ca3bfb38bb7e9c2, which held camera in room 5594 at 4768.68:15.57:578.28:285.5:56.8. dropped 3925be6ecc236f9aabc01ba5dfaaca13, which held camera in room 14554 at 5014.2:28.1:2149.94:48.9:71.8. dropped e9451e932eb7d7e928cb48a6c2714c34, which held camera in room 11426 at 3356.33:31.86:2222.3:4.5:31.2. dropped 5c88f053f3fc4794da95432597304f9a, which held camera in room 109292 at 7824:-7.8:576:174.9:-24.8. dropped 4ad587c2ed0017f777df79cb4b65fe29, which held camera in room 106813 at 8410.54:22.89:792.08:356.9:50.3. dropped c44b79f8b34377b1386d708d722aef56, which held camera in room 107213 at 8556.29:29.3:806.56:356.9:50.3. dropped 0519b5c828b94f9ce95bf83ab9c8594e, which held camera in room 107213 at 8563.5:29.29:797.2:356.9:50.3. dropped bfd96b2fce2929586317050f92b83700, which held camera in room 7211 at 6140.45:36.34:661.98:29.7:43.7. dropped dbdede51c5e55b3a5f5d7d8ae894a0fc, which held camera in room 119261 at 5670.77:4.86:1452.78:260.5:38.5. dropped d09a279d1c0deb157eab54bb755dccbc, which held camera in room 14640 at 5193.34:60.24:2205.04:27.6:40.8. dropped 1079f41023c977bc8387ff3fa70a82e1, which held camera in room 8536 at 6881.5:127.17:217.38:352.3:56.1)

## Note 2026-12-25

2026-12-25 (Bugfixing): cured on main 2b2f4c53c2: ways_ends_smoke passes, the ends of 8413/8416 aim 0 off (ways_ends_smoke.log in storage/rented/results/fix-432-cave-way-out-1225-1225-043852-3993115). Proposed for closing by someone other than this session.

## Closed by the user, 2026-12-28

> Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
