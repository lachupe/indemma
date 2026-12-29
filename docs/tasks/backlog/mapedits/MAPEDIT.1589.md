---
id: "MAPEDIT.1589"
kind: "mapedit"
status: "open"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "Tharbad reshaping"
verification: {"visual": "Narrow lane, green climb, south steps, north landing closed, all exits preserved"}
topic_plan: "self"
fast_check: "Offline map and geometry checks"
deep_check: "Inspect lane, roof and landing after bake"
review: {"reviewer": "secondlane-codex", "model": "gpt-6.3-astra", "day": "2026-12-29", "sha": "b863e3607c6a", "verdict": "land", "check": ["test_built_floor.py", "test_hill_doors.py", "test_way_kinds.py", "built_floor_smoke", "way_mouth_smoke"], "remaining": "Visual check of vine, steps, landing and workshop after bake", "source": "<storage>/topics/tharbad-29/second-review.md", "topic": {}, "recorded_by": "01a2bf6d-8c74-79d2-83a6-f602c358202f"}
implementers: ["01a2bf6d-8c74-79d2-83a6-f602c358202f", "Tharbad reshaping"]
stage: "handed-over"
branch: "mapedit/tharbad-inn-29"
worktree: "mume3d-tharbad-lane-29"
stage_note: "Replacement handover includes previous d1402365e5 and newer main covered-bridge rule. No further changes to lane, crossing or docks. Visual acceptance remains open pending package bake and approaches per <storage>/topics/tharbad-29/postbake.md."
assignment: {"session": "01a2bf6d-8c74-79d2-83a6-f602c358202f", "name": "Tharbad reshaping", "machine": "archalpha", "worktree": "mume3d-tharbad-lane-29", "branch": "mapedit/tharbad-inn-29", "started": "2026-12-29T09:06:30Z"}
---

# MAPEDIT.1589 — Tharbad — narrow Chapman’s Lane, climb the inn vine, step down to the landing

## Request

2026-12-29, Tharbad reshaping. “So, start reshaping Tharbad. Start with Chapman's Lane and work through the plan.”
c95825a3b8abdc22d54540c311c61c88
  rooms: Chapman's Lane (11578)
>   exit S needs a bit more love. Some stair or so

68c1ac3b5c91efda93e10257aa57b548
  rooms: A Landing (11576)
>   place some block to the north? block the exit

11135cdfe619920e073c0d3890f464f5
  rooms: Chapman's Lane (11578)
>   place the ladder up on either northern building or eastern building. Just a normal ladder. ACTUALLY the description states is it a huge, green VINE going up

de67531218393d0a49ab023e87026688
  rooms: Chapman's Lane (11578)
>   This is also A NARROW LANE. The description also suggests there is a building  west, towards the street

## Acceptance

- Narrow the lane with building backs. Climb the green vine at the east side. Show steps south to the lower lane and close the apparent north route from the landing while keeping the inn visible. Preserve all exits, the workshop and roof group.

## Validation

Capture rooms: 11578, 11577, 11576, 11579
Inspect the whole route and climb in both directions after bake.

## Edit and acceptance

11578 (214,-190,0) wide to enclosed. 11577 (214,-191,-1) descent to stone stairs. 11576 (215,-191,-1) false north opening to bank. 11579 (214,-190,2) stays beside 11584. Undo by reverting the ticket change.

## Note 2026-12-29

Set workshop 11580 back to the southern half, centre (214,-190.25,1), size 1 by 0.5. Vine at (214.38125,-189.75) now clears its north wall by 4m. Keep all exits. Layout 3l and steps 3, 3r, sides, ways and seat change. Estimate 3l about one minute, downstream in package. Existing controls, unchanged street shapes, exits and unrelated climb materials must match. Compare in package. 165 Python tests passed, 73 stair checks after fixes. Visual verification pending.

## Note 2026-12-29

Before package, compared old and new way material output byte for byte for 864 climb ends from the kept rooms.json.gz using <storage>/topics/tharbad-29/compare.py. Only 11578 up and 11579 down change, from stone to vine. bake.needs predicts 3, 3l, 3r, 5, 6e, 6w, 7k, 7p, 7s, 8, 8g, 8s, 8t, 8w, people, world. Check the two openings, lower ramp, props and paired climb after bake. Remaining street levels and unrelated ways should be unchanged.

## Independent review 2026-12-29 · b863e3607c6a · secondlane-codex

- reviewer: secondlane-codex
- model: gpt-6.3-astra
- day: 2026-12-29
- sha: b863e3607c6a
- verdict: land
- check: test_built_floor.py, test_hill_doors.py, test_way_kinds.py, built_floor_smoke, way_mouth_smoke
- remaining: Visual check of vine, steps, landing and workshop after bake
- source: <storage>/topics/tharbad-29/second-review.md
- recorded_by: 01a2bf6d-8c74-79d2-83a6-f602c358202f
