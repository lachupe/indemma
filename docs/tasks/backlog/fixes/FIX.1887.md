---
id: "FIX.1887"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Check six cave rooms for a second roof"
verification: {"visual": "No house roof stands over the cave hollow of the six rooms, seen from the room and from a neighbour"}
topic_plan: "self"
fast_check: "tests/test_edges_houses.py: a room the shell draws is no building; a stated building is"
deep_check: "tools/quick_gate.sh --landing, then the shipped layout after the bake holds no building for a shell room"
stage: "handed-over"
branch: "fix/no-roof-over-shell-rooms-1226@a43ef063f06417e7f9a1278b84502bde876f43c9"
worktree: "modest-hermann-129dbc"
stage_note: "Lands after MAPEDIT.891; needs a bake"
assignment: {"session": "32dd8989-1197-4493-b6b7-8813e331d114", "name": "Check six cave rooms for a second roof", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "modest-hermann-129dbc", "branch": "fix/no-roof-over-shell-rooms-1226@a43ef063f06417e7f9a1278b84502bde876f43c9", "started": "2026-12-26T11:47:10Z"}
implementers: ["32dd8989-1197-4493-b6b7-8813e331d114", "Check six cave rooms for a second roof"]
review: {"reviewer": "indemma-reviewer agent, combined branch", "model": "opus", "day": "2026-12-26", "sha": "2e152847ce15", "verdict": "land", "check": ["test_edges_houses.py"], "source": "storage/topics/six-lids-1226/combined/review.md", "topic": {}, "recorded_by": "32dd8989-1197-4493-b6b7-8813e331d114"}
---

# FIX.1887 — Six rooms the cave shell draws are also buildings with a house roof (120746, 7593, 112597, 98628, 17282, 110128)
## Goal and scope

Request: the user, 2026-12-26, passed on by the session that built MAPEDIT.891 (the wooden inside of rooms in a tree's trunk): "Start a session. A new session checks them with pictures and fixes the rule if needed".
Outcome: a room whose hollow the cave shell draws has no second roof. Six rooms have both a cave shell and a building in the shipped layout.var: 120746 Dusty Passage, 7593 Troll Hole, 112597 Ranger's Home in a Large Tree, 98628 A Dark Burrow, 17282 Mossy Den, 110128 Razputin's Den. First pictures, then the rule.
Depends on: MAPEDIT.891 (branch mapedit/891-trunk-inside-1226 @ 938ef69716), which stops trunk rooms from being buildings in the same function; this lands after it and needs a bake.
Constraints: one rule in MapBuildings.housed(), read from the fact that says who draws the room; a room a person calls a building keeps its roof; rooms that are really houses keep what their words say.

Fact and owner: building.one_roof (bake/layout_py/map_buildings.py) reads the cave shell's rooms (bake/cave_shell/shell_members.py, pieces shell_room).

Capture rooms: 120746 120747 7593 7594 112597 98628 17282 110128

## Acceptance

- No room the cave shell draws has a building in layout.var, unless a person calls it a building.
- No house roof stands over the hollow of these rooms, seen from the room and from a neighbour.
- No other room loses its building.

## Validation

test_edges_houses.py for the rule; tools/quick_gate.sh --landing; the shipped layout after the bake.

## Decisions and evidence

- 2026-12-26, measured on the shipped layout: 3,710 rooms are the shell's, exactly these six have a building.

## Handoff / resume

Updated: 2026-12-26
Commit: a43ef063f06417e7f9a1278b84502bde876f43c9 on fix/no-roof-over-shell-rooms-1226, on top of MAPEDIT.891's branch (the reviewed b9cfebfb01 plus one commit that changes no file)
Implemented: MapBuildings.housed() asks the cave shell's own record; 120746, 7593, 98628, 17282 and 110128 lose their building, 112597 keeps it.
Validation: test_edges_houses.py; quick_gate --landing passed on the rented machine; independent review: land (<storage>/topics/six-lids-1226/review-1887.md).
Next action: land after MAPEDIT.891, in a bake.
Blockers / unverified: no picture with the fix yet. After the bake look at 7593 from 7594, and at 120746 from 120747 and 120745.

## Pictures 2026-12-26

Main @ b39b2e307a, 18 pictures, <storage>/topics/six-lids-1226/ (sheet-a.png to sheet-e.png). Real and visible in two rooms: from 7594 a wooden pitched house roof floats over the Troll Hole 7593; from 120747 a pale flat house roof lies over the rock hollow of 120746. The other four (112597, 98628, 17282, 110128) are alone in their space: no neighbour sees them, and no second roof shows from inside or from the land; their record was double all the same. 112597 is called a building by a person (MAPEDIT.262, the user: 'this is rangers home IN A TREE, not a cave'), so it keeps its building.

## Independent review 2026-12-26 · b9cfebfb0172 · indemma-reviewer agent, 2026-12-26

- reviewer: indemma-reviewer agent, 2026-12-26
- model: opus
- day: 2026-12-26
- sha: b9cfebfb0172
- verdict: land
- check: test_edges_houses.py
- source: storage/topics/six-lids-1226/review-1887.md
- recorded_by: 32dd8989-1197-4493-b6b7-8813e331d114

## Independent review 2026-12-26 · 2e152847ce15 · indemma-reviewer agent, combined branch

- reviewer: indemma-reviewer agent, combined branch
- model: opus
- day: 2026-12-26
- sha: 2e152847ce15
- verdict: land
- check: test_edges_houses.py
- source: storage/topics/six-lids-1226/combined/review.md
- recorded_by: 32dd8989-1197-4493-b6b7-8813e331d114
