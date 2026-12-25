---
id: "FEAT.763"
kind: "feature"
status: "needs-verification"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
worker_size: "large"
requests: ["MAPEDIT.1527"]
verification: {"scenario": "two hillside rooms share one height along their line, land and fences follow it, and every other frame is byte for byte as before"}
topic_plan: "self"
fast_check: "tests/test_hillside.py"
deep_check: "tests/town_hillside_smoke.gd; pictures after the bake"
stage: "in-progress"
branch: "feat/town-hillside-1224"
worktree: "mume3d-hillside"
assignment: {"session": "1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a", "name": "House kit", "machine": "archalpha", "worktree": "mume3d-hillside", "branch": "feat/town-hillside-1224", "started": "2026-12-24T15:20:07Z"}
implementers: ["1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a", "House kit"]
review: {"reviewer": "claude-reviewer", "model": "claude-sonnet-5-5", "day": "2026-12-24", "sha": "4da3b460338f", "verdict": "land", "check": ["test_hillside.py"], "remaining": "ticket-3 bank test; pictures after bake; smoke not run here", "source": "<storage>/topics/feat-633/review-43/claude-1221/review-rivendell-hillside-1224.md", "topic": {}, "recorded_by": "1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a"}
---

# FEAT.763 — Ground inside a town can slope as a hillside: Rivendell's vineyard lane rises above the great house
## Goal and scope

Request: the user, 2026-12-24: "I like the idea of raising that ground. Please try to slope it. Try to find a solution for this." No steps in the lane.
Outcome: a town may state a `hillside` (points x, y, height; the rooms that stand on it). Its outdoor rooms, the land round them, their fences and rails, the home doors and the drawn storeys read that one height. First use: the vineyard lane of Rivendell. Not in scope: the ledge below the house, the bridge, the river, 8045.
Depends on: MAPEDIT.1527 (the town plan, the branch this one starts from)
Constraints: ADR 0018 (outdoor heights are land or hand elevation, never storeys), ADR 0180 (a village on a slope steps with the land), ADR 0212 (one writer a fact)

Fact and owner: new: space.hillside, owner bake/inputs/hillside_spec.py

## Acceptance

- Two rooms that stand on the hillside have one height along their shared line: no step, no trough.
- No path of the hillside is steeper than 17 percent.
- The bank between lane and house is planted slope, under 30 degrees outside the home plots; no sheer wall.
- A town that states no hillside is byte for byte as before; Bree and Moria by name.
- On the lane every storey of the great house and the northern part is drawn.
- A walker finds the floor from end to end of the long climbs.
- The ways 105212-105219, 115621-105227-105225 and 8020-101335 meet where their floors meet.

## Validation

Fast: tests/test_hillside.py. Deeper: tests/town_hillside_smoke.gd, tests/test_frame_land.py, tests/test_layout_elevation.py, tests/test_bree_hill_slope.py, tests/test_relief_height.py, tests/test_hand_exits_meet.py.
Pictures after the bake: from the lane at the small park to the south, from the courtyard to the north, both turns, up the west climb.

## Decisions and evidence

<Conclusions needed to continue; links to research/logs, not pasted transcripts.
Mark proposals and name who decided each change.>

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>

## Goal and acceptance 2026-12-24

Request: "I like the idea of raising that ground. Please try to slope it. Try to find a solution for this." (the user, 2026-12-24). No steps in the lane. Outcome: a town may state a `hillside` (points x, y, height; the rooms that stand on it). Its outdoor rooms, the land round them, their fences and rails, the home doors and the drawn storeys read that one height. First user: the vineyard lane of Rivendell. Acceptance: (1) two rooms on the hillside have one height along their shared line, no step and no trough; (2) no path over 17 percent; (3) the bank is planted slope, no open face over 30 degrees outside home plots; (4) a town without a hillside is byte for byte as before, Bree and Moria by name; (5) on the lane every storey of the house is drawn; (6) a walker finds the floor from end to end of the long climbs; (7) the three ways 105212-105219, 115621-105227-105225, 8020-101335 meet where their floors meet.

## Built 2026-12-24

Steps 1 to 4 are on feat/town-hillside-1224; ADR 0543, bake rule 5.16. ROOM_SIZE_MAX stays 6: 101335 did not need more, 8020 grew north instead (1x1 to 1x3.5). Moved placements: 8020; 105227 (0.5x5, the garden path); 8064 and 8062 to half a cell; the homes 95144 (whole plot west of 8020's upper end, not the half plot) and 110004 (397,-22); 99001 pinned where it stood. Grades: west 13.75, east 14.9, garden path 14.4 percent; open bank under 30 degrees; a wall of about 3 m stands behind the northern part. Every other frame's land is byte for byte as at 8ebc05772a (621 of 622, Bree and Moria by name). A landing needs a found refresh by its writer: the layers changed. From 101332 the great house's highest ridges stand 1.4 to 2.0 m over the eye; a lane 2.1 m higher would clear them at 16.4 and 16.9 percent (proposal). Only a bake shows the rooms, fences and ways.

## The town two cells narrower 2026-12-24

The plan branch's applied layer (8bd3c230b4) is merged and the hillside's points moved with it. Climbs: west 13.75 percent, east 14.9 percent. The lines of 8020 and 8064 sit in the plan's own specs. Ground stated below its storey's floor now lies at its stated height, so that the same statement can carry a ledge under the town. Rented tests at d6dffe17a3: 16 of 17 passed; the red one, two cases of test_land_ways, is red on the base too and fixed on main.

## The three open ways 2026-12-24

Read from the light layout at ab828686b3, heights over the courtyard at the middle of the shared line: 8020-101335 2.5 and 2.5; 105212-105219 9.2 and 9.2, storeys -1 and 0 (the archway climbs from 4.6 to 9.2 and is level beside the platform); 115621-105227 0.0 and 0.0, storeys -2 and 0. Each of the three is the ground itself, with no stair.

## The ledge below the house 2026-12-24

On the same statement: upper ledge -0.5 to -0.7, lower ledge -3.4, river -3.85, the pier 7989 falling from -0.55 to -3.3 at 17 percent, the river track 8029 from 0 to -3.3. The ledge note's table gave the river -5.0 and the high path one metre over the room under it; both are changed for a pier one can walk and a floor one can stand under. The ways ratchet stands at 0.

## Handed over 2026-12-24

Tip ed7efc3c4f, rented run 17 of 17. Left: merge the plan e2fc88c707, the bake rule's number, solid sides for the ledge stairs, the seat of the oak place, pictures, FIX.1672. The order, commands and traps stand at the top of storage/topics/feat-633/review-43/claude-1221/hillside-1224.md.

## Independent review 2026-12-24 · 4da3b460338f · claude-reviewer

- reviewer: claude-reviewer
- model: claude-sonnet-5-5
- day: 2026-12-24
- sha: 4da3b460338f
- verdict: land
- check: test_hillside.py
- remaining: ticket-3 bank test; pictures after bake; smoke not run here
- source: <storage>/topics/feat-633/review-43/claude-1221/review-rivendell-hillside-1224.md
- recorded_by: 1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a
