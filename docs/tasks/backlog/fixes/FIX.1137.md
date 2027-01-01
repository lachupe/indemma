---
id: "FIX.1137"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
track: "Bugfixing"
implementers: ["2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "Bugfixing"]
landed: "ac0fd947d9b6 2027-01-01"
landed_work: "e86bed2c3f62"
review: {"reviewer": "Reviews (Antigravity)", "model": "Neon", "day": "2026-12-31", "sha": "2b9dd581a1", "verdict": "land", "check": ["geo_tool_smoke"], "source": "<storage>/topics/bugfixing-1230/review-338.md", "topic": {}, "recorded_by": "a0e895b6-df63-46c6-abb0-413419ccc780", "landed": "ac0fd947d9b6 2027-01-01"}
user_word: {"quote": "We can add it and count times it hits and each time find out how this happened", "day": "2027-01-01", "source": "Bugfixing session, answer to the question whether 18 to 29 seconds per run is fine for the geo map tool; the counting and the earlier check are FIX.2523", "recorded_by": "2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a"}
closed: "2027-01-01"
---

# FIX.1137 — geo_tool's live layout (laid_live) goes with the GD layout stack (bake split batch 4/5)
## Goal and scope

`tools/geo_tool.gd` still lays the map out live: `laid_live()` is the old `HeadlessWorld.load` body on `LayoutPipeline`
(old-code batch 3a kept it, because a fixture bake of the stack took 242-339 s cold against 117 s live). It goes when the
GD layout stack goes (bake split batch 4/5): geo reads the baked world (`HeadlessWorld.load`) or a fixture bake, and
`laid_live()` is deleted.

Fact and owner: none new; the layout is the bake's (Python layout steps).

## Acceptance

- `tools/geo_tool.gd` names no `LayoutPipeline` and has no `laid_live()`.
- geo's report runs on the baked world in a time the user accepts (the fixture bake's warm run was 11 s).

## Validation

The geo smokes in the quick gate; one geo run on the shipped map, its time recorded here.

Named checks: geo_tool_smoke asserts that geo_tool.gd names no LayoutPipeline and has no laid_live(), and runs on the baked world.

## Decisions and evidence

Bake reshaping, 2026-12-14: geo stays live in batch 3a; the review of 3a (80ee42422e) asked that this be tied to batch 4/5.

## Handoff / resume

Updated: 2026-12-31
Commit: 2b9dd581a1 (branch fix/geo-baked-1231)
Implemented: geo_tool.gd reads the baked world through HeadlessWorld.load and lays nothing out at load; laid_live() and its LayoutPipeline use are deleted. The GD stack in tools/found_gd stays.
Validation: on 2b9dd581a1, landing gate passed (4 of 4 tests, 21 Python modules); 8 of 8 named smokes passed (2 cached). Shipped-map runs of main's and the branch's geo_tool.gd on the rented machine. Time, wall seconds with Godot start on a crowded machine (not a clean benchmark): branch 18 to 29 s for the quiet runs (verify, lost, box, space), main 81 to 356 s across its runs. Differences in facts: built rooms' sizes (1x1 before, 2x2 baked: the bake's words-size rule) and three Shire spaces' kind (house before, village baked), with the counts and relax box that follow them; the old live stack lacked both bake rules.
Next action: one independent review, then PLEASE LAND.
Blockers / unverified: no review yet. After `geo apply`, places and frames stay the last bake's until the next bake (geo warns). A real apply on the shipped map was refused by the tool's own rule in both versions, so writing is covered by geo_tool_smoke only.

## Independent review 2026-12-31 · 2b9dd581a1 · Reviews (Antigravity)

- reviewer: Reviews (Antigravity)
- model: Neon
- day: 2026-12-31
- sha: 2b9dd581a1
- verdict: land
- check: geo_tool_smoke
- source: <storage>/topics/bugfixing-1230/review-338.md
- recorded_by: a0e895b6-df63-46c6-abb0-413419ccc780

## Note 2026-12-31

31 Dec: review 338 LAND at 2b9dd581a1. All tests it names have passed there (geo_tool, room_moves, edit_step, lost_places smokes) and the landing gate too. No script edits a hand layer and asks geo again before a bake; someone doing so by hand gets the last bake's positions with a warning. House kit was asked about that at 05:25, no answer yet. To be handed over after the 31 December bake has landed.

## Note 2027-01-01

Closing review 1 Jan on main b23d4ebf76: code side met: geo_tool.gd unchanged since its review. Only open point: the run time the user accepts has no recorded word.

## Closed by the user, 2027-01-01

> We can add it and count times it hits and each time find out how this happened

Source: Bugfixing session, answer to the question whether 18 to 29 seconds per run is fine for the geo map tool; the counting and the earlier check are FIX.2523. Recorded by 2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a.
