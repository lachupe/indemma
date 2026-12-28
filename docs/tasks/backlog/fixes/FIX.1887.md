---
id: "FIX.1887"
kind: "fix"
status: "done"
priority: "P1"
track: "Hardening"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"visual": "No house roof stands over the cave hollow of the six rooms, seen from the room and from a neighbour"}
topic_plan: "self"
fast_check: "tests/test_edges_houses.py: a room the shell draws is no building; a stated building is"
deep_check: "tools/quick_gate.sh --landing, then the shipped layout after the bake holds no building for a shell room"
implementers: ["0fc0e7ae-d4ba-45fe-aa8d-3d2438043dfe", "32dd8989-1197-4493-b6b7-8813e331d114", "Check six cave rooms for a second roof", "Open mapedit tickets"]
landed: "2e152847ce15 2026-12-27"
landed_work: "7dcb7b265421"
review: {"reviewer": "indemma-reviewer agent, combined branch", "model": "opus", "day": "2026-12-26", "sha": "2e152847ce15", "verdict": "land", "check": ["test_edges_houses.py"], "source": "storage/topics/six-lids-1226/combined/review.md", "topic": {}, "recorded_by": "32dd8989-1197-4493-b6b7-8813e331d114", "landed": "2e152847ce15 2026-12-27"}
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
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
Commit: 2e152847ce1577aa05eb90130aeeb107ab2b159a on fix/shell-roofs-and-built-rooms-1226, which carries this, FIX.1891 and MAPEDIT.891; it replaces a43ef063f0 and b94a929ca6
Implemented: MapBuildings.housed() asks the cave shell's own record. With FIX.1891, 7593, 98628, 17282, 110128 and seven trunk rooms lose their building; 120746 and 112597 leave the shell and keep theirs, as built rooms.
Validation: test_edges_houses.py; quick_gate --landing passed on the combined commit; independent reviews: land (<storage>/topics/six-lids-1226/review-1887.md and combined/review.md).
Next action: merge, then the found refresh (three facts.masonry records go: 112597, 120746, 17176), then the bake.
Blockers / unverified: no picture with the fix yet. After the bake look at 7593 from 7594; 120746 from 120747 shows a flat roof over a built hall, as its neighbours 120745 and 120748 have, which is right.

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

## Hand-over 2026-12-27

Tip handed over for the second bake: fix/shell-roofs-and-built-rooms-nb2-1226 @ 7dcb7b2654 (the stage line still names the older aaecaebba4).

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
