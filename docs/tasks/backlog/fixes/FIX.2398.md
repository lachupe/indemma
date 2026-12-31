---
id: "FIX.2398"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Bugfixing"
track: "Bugfixing"
verification: {"scenario": "From 2016 at the camera of FIX.2258 no black face and no pit beside the hut"}
topic_plan: "self"
fast_check: "picture of 2016"
deep_check: "quick_gate --landing"
implementers: ["2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "Bugfixing"]
stage: "in-progress"
branch: "fix/cave-mouth-land-0101"
worktree: "mume3d-bf-2143"
stage_note: "In work since 31 Dec evening, brief in storage/topics/bugfixing-1230/o4-mouths"
assignment: {"session": "2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-2143", "branch": "fix/cave-mouth-land-0101", "started": "2026-12-31T19:46:46Z"}
---

# FIX.2398 — Black pit at the south-west corner of the dug-in hut of 2005, seen from 2016
## Goal and scope

Request: the 2016 half of FIX.2258, split off on 2026-12-30; its 580 half is cured on fix/2240-2258-stairs-patches-1230.
Outcome: no black faces and no one-point ridge beside the hut dug into the slope west of 2005 ("chalkstone").
Cause: the rock border ridge on 2004's closed south side is cut from both sides by the step 2004|2005 and by the hut's terrace (bake/planes/building_fronts.py). surface_blades lets blades down before the planes stage, so what the planes stage leaves is never let down. Why the client draws the two faces pure black is not known.
Constraints: a second blade pass over the whole map would move land in up to 1113 cells and take ridges the words ask for: a design choice, not to be built without a decision. Narrow option: only within 4 points of a laid house front (12 fronts).

## Acceptance

- From 2016 at the camera of FIX.2258 the hut's south-west corner shows no black face and no pit.
- Ridges asked for by the rooms' words stay as they are elsewhere.

Capture rooms: 2016 2005 2004

## Evidence

- <storage>/topics/mapfix-1230/2240-2258.md, part "2016", and work/blades.py there.

## Note 2026-12-31

31 Dec: main 2081f0838b, from 2016 toward the south-west: no black face or pit in this view (v2398.png, same run); the ticket's own camera (FIX.2258) is still owed before it can close.
