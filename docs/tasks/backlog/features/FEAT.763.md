---
id: "FEAT.763"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "House kit"
worker_size: "large"
requests: ["MAPEDIT.1527"]
verification: {"scenario": "two hillside rooms share one height along their line, land and fences follow it, and every other frame is byte for byte as before"}
topic_plan: "self"
fast_check: "tests/test_hillside.py"
deep_check: "tests/town_hillside_smoke.gd; pictures after the bake"
implementers: ["1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a", "House kit"]
stage: "in-progress"
branch: "feat/town-hillside-1224"
worktree: "mume3d-hillside"
assignment: {"session": "1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a", "name": "House kit", "machine": "archalpha", "worktree": "mume3d-hillside", "branch": "feat/town-hillside-1224", "started": "2026-12-24T15:20:07Z"}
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
