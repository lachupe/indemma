---
id: "FIX.480"
kind: "fix"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
closed: "2026-12-12"
---

# FIX.480 — Instance rooms with no floor: 12815 Underground Cavern and the room south draw only walls; class check that every instance room has a floor

## Goal and scope

The user's walk, 2026-11-13 (~16:5x screenshot): 12815 Underground Cavern, and the room south of it, draw no floor, only walls. Bugfix; right after the 709 pier fix.

Class: every room of an instance (miniature space) must have a floor under it. Find the cause (floor made only for rooms with a ground reading? instance land missing: see FEAT.231), fix at the source, and add a check over all instance rooms.

## Acceptance

- 12815 and the room south of it show a floor at the right level.
- Contract/check over every instance room: has a floor piece or ground; count of floorless instance rooms before -> 0 (named exceptions only with a quoted reason, e.g. open air or water).

## Validation

A test that asserts the rule for any map (not today's room list), `tools/quick_gate.sh`; one off-screen look at 12815 only when the user asks for captures.

## Decisions and evidence

Related: FEAT.231 (instance land from the bake), MAPEDIT.534 (earlier request on the instance around 12815). Source: laptop-channel HANDOVER-2026-11-13, queue additions 16:46.

## Handoff / resume

Updated: 2026-11-13 (Europe/Berlin)
Commit: `69e34abecdadc60962702a00b634166c52dc1bbb` (implementation; the branch-tip handoff commit adds this record)
Implemented: removed the frame-based suppression in `PlaceFloor.natural_terrain()`, so an instance is only a coordinate frame and natural INDOORS rooms get the same land/name classification as world rooms. Added a synthetic rendered-floor regression and a map-wide instance-floor census.
Count: shipped main has 8,602 instance rooms. The old frame shortcut suppressed the intended natural floor in 901 of them; after the fix 0 natural floors are suppressed and 0 rooms lack a concrete floor terrain. The targeted runtime probe builds a `Ground/TerrainSurface` for 12815 as MOUNTAINS (rock) and for its south room 12816 as INDOORS (ready for its separately recorded earth material).
Validation: `place_floor_smoke.gd` passed 20 checks; `instance_floors_smoke.gd` passed 3 checks and printed `8602 instance rooms, 901 natural floors, 0 floorless`; the targeted headless room-node probe passed. `tools/quick_gate.sh` and `tools/handover_check.sh` passed on the final handoff commit.
Next action: lead lands `fix/480-instance-floors`, then the user can verify the two rooms during a normal walk.
Blockers / unverified: no preview bake, capture, or visible window was run, as required by the worker brief; the user's visual verification remains.

## Acceptance 2026-11-27: broken

The user's words (tools/accept.py, 2026-11-27-0018.json):

> Well, it is drawn now, but it should be cave / cavern. Plus there is a stream further west south

Capture rooms: 12815

## Verification 2026-11-27: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> 12815 has floor but still reads as a brick/plank stone building interior, not cave; south room/stream not cavernous

Look at: 12815 and room south 12816, west stream

Pictures:

## Triage 2026-11-30

Verdict c (failed verification, still open): Floor suppression removed (69e34abec lineage, landed via 28d666587/3c017da02); 12815 now has a floor but acceptance 2026-11-27 and verification 2026-11-27 say it reads as a brick/plank stone building interior, not a cavern; the stream west/south is not cavernous. Owner: caves (cave shell). Table: docs/tasks/triage-stale-1130.md.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk close of the maybe-covered bugs: later work probably fixed it); not re-verified by picture. Triage evidence: floor suppression removed (28d666587/3c017da02); 12815 has floor; 11-27 verification: reads as building interior
