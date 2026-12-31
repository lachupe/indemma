---
id: "FEAT.925"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "mume-08"
verification: {"scenario": "No changed cave gains a census fault; neighbours, doors, stairs and hidden ways keep their place", "visual": "About 12 rooms, map view and low view, one or two a connection type"}
worker_size: "large"
topic_plan: "self"
fast_check: "tests of the size layer and the cave shell on made-up caves"
deep_check: "every changed cave built in memory before and after, hidden patches included: the cave shell census finds no new fault"
implementers: ["54e154a7-3081-5c03-b42b-fff125ad7225", "mume-08"]
stage: "in-progress"
branch: "feat/cavern-sizes-1231"
worktree: "mume3d-cavern-sizes"
assignment: {"session": "54e154a7-3081-5c03-b42b-fff125ad7225", "name": "mume-08", "machine": "archalpha", "worktree": "mume3d-cavern-sizes", "branch": "feat/cavern-sizes-1231", "started": "2026-12-31T15:09:16Z"}
---

# FEAT.925 — Caverns at the size their words give: higher roofs, wider halls, every connection sound

## Goal and scope

Request: The user, 2026-12-30: "One general remark about caves I think they are too small. Too narrow. Most of the time." 2026-12-31: "Yes, please, prepare a plan to make caverns bigger. Be careful in places, where caves and caverns connect to the other rooms etc"; on the plan: "Start building". Plan: indemma-knowledge proposals/cave-sizes-2026-12-31/PLAN.md. Tunnels, Moria and halls set by hand stay as they are.
Outcome: 111 halls and caverns whose room texts call them great get the roof and width their words give. Moria, the halls set by hand, five guessed halls and all tunnels are left out.
Constraints: ADR 0190 (one hall, one roof), 0091, 0479, 0504 (hidden ways stay hidden).
Fact and owner: new: data/world/readings/cave_sizes.json, written from the reading, read by tools/readings_ceilings.py (roofs) and bake/cave_shell/space.py (width).

## Acceptance

- The halls of data/world/readings/cave_sizes.json have the roof written there, and the wide ones fill their cell (15 of 16 units).
- No cave gains an open edge, a blocked way, an uncut exit or a hole in a roof against the bake before.
- Tunnels keep their width and height, and a hall's way into a tunnel is as wide as it was.
- No stair up ends in mid-air under a raised roof.
- The user has looked at the finished pictures of the rooms named under Pictures.

## Validation

test_cave_way_widths.py, test_readings_ceilings.py; every changed cave built in memory before and after, hidden patches included (knowledge repository, readings/caves-size-2026-12-30/before_after.py); pictures of the rooms below.

## Pictures

Capture rooms: 16511 116772 119235 115848 118889 115435 8104 118902 112148 117193 552 116201
