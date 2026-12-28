---
id: "FIX.1980"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
requests: ["MAPEDIT.1354"]
verification: {"visual": "The land under 109989 draws whole, no dark square, from 109989 and from 109990"}
topic_plan: "self"
fast_check: "tests/test_ground_owners.py"
deep_check: "drawn_ground_smoke, plate_cut_smoke"
implementers: ["0fc0e7ae-d4ba-45fe-aa8d-3d2438043dfe", "Open mapedit tickets"]
landed: "1e79a2d1dd86 2026-12-27"
landed_work: "e21724bdff68"
review: {"reviewer": "land-reviewer-1227", "model": "opus", "day": "2026-12-27", "sha": "e21724bdff", "verdict": "land", "check": ["test_ground_owners.py"], "remaining": "picture of 109989 and 109990", "source": "<storage>/topics/mapedits-1226/review-1980.md", "topic": {}, "recorded_by": "0fc0e7ae-d4ba-45fe-aa8d-3d2438043dfe", "landed": "1e79a2d1dd86 2026-12-27"}
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.1980 — 27 rooms up a tree cut a hole one room large in the land under them (109989 On a Branch)
## Goal and scope

Request: found while checking MAPEDIT.1354 (the user of 109989: "no quite on a branch and a cut in half by the platform"): the ground under the platform is a flat dark square.
Outcome: the land draws under every room up a tree that lays no floor plate; bridges and lifted miniatures stay as they are.
Depends on: none. Regression of FIX.1367.
Constraints: one rule for the game and the bake's mirrors; no room list.

Fact and owner: GroundHeight.land_draws() (src/shared/map/height/ground_height.gd)

## Acceptance

- The land under 109989 On a Branch draws whole, seen from 109989 and from the garden 109990.
- The land under bridges and under the platforms 118067 and 22494 draws as before.

## Validation

Capture rooms: 109989, 109990, 118067
Fast: tests/test_ground_owners.py, plate_cut_smoke, drawn_ground_smoke.

## Decisions and evidence

Cause, read from code and data, no probe: a room `aloft` draws no plate (map_terrain.gd), land_draws() is false for it because its cell is not owned, so ground_textures.gd masks the land away. 27 rooms. Notes: <storage>/topics/mapedits-1226/dark-square-1354.md

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>

## Built 2026-12-27

fix/land-under-tree-rooms-1227 @ e21724bdff: land_under_aloft() in land_draws(), same rule in ground_choice.py and ground_owners.py. Python tests red before, 122 green after; 8 Godot smokes green on the tip (their red without the fix not shown). In review; picture of 109989 next (views ready: arch storage/tmp-mapedit-shots1980.sh). Left to look at: the land under the deck may lie 0.3 lower than around it.

## Independent review 2026-12-27 · e21724bdff · land-reviewer-1227

- reviewer: land-reviewer-1227
- model: opus
- day: 2026-12-27
- sha: e21724bdff
- verdict: land
- check: test_ground_owners.py
- remaining: picture of 109989 and 109990
- source: <storage>/topics/mapedits-1226/review-1980.md
- recorded_by: 0fc0e7ae-d4ba-45fe-aa8d-3d2438043dfe

## Picture 2026-12-27

On e21724bdff (rented run fix-land-under-tree-rooms-1227-1227-005959-2934872), <storage>/ticket-shots/fix1980-1227/: branch.png, branch-low.png (109989), garden.png (109990): the land under the deck draws whole, no dark square; no visible step at the cell's edge; the ground there is barer and a shade cooler than round it. deck-in.png (118067) unchanged.

## Landing 2026-12-27

The coordinator: goes in the second bake (after nb2), not the morning delta.

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
