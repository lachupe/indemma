---
id: "FIX.1252"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"visual": "Shaft rim at dressed stone well (2713/2712) uses dressed stone matching the room instead of rough rock"}
topic_plan: "self"
fast_check: "Focused climb shaft rim material smoke test"
deep_check: "quick_gate --landing + visual check"
landed: "d011c2a5f81b 2026-12-19"
implementers: ["agy-ca702afd"]
review: {"reviewer": "fresh reviewer 491d525f (Antigravity subagent)", "day": "2026-12-19", "sha": "5ee3da7fac", "verdict": "land", "check": ["test_way_kinds.py"], "source": "reviewer's own transcript, Antigravity session 491d525f (verdict PASS); it judged the diff of 5ee3da7fac, compared line by line on 2026-12-22", "landed": "d011c2a5f81b 2026-12-19", "topic": {}, "recorded_by": "de1f7735-7aa1-43a8-b8e6-bbcdf0609d17"}
---

# FIX.1252 — A climb's shaft rim is always drawn as rough rock: the dressed white stone well at 2713 (up to 2712 A Water Well) shows a rock face
## Goal and scope

Request: Found by the review of FIX.1000 (<storage>/ticket-analysis-1216/review-1000.md, 2026-12-17): the climb out of the well at 2713 (up into 2712 "A Water Well") is drawn as a rough rock face, though the well's walls are dressed white stone (masonry worked, walls dressed_stone). The way's words gave material "rock" while the sentence says "white stone"; and the shaft rim (`build_shaft_rim`) always passes "rock" to Mesher.rock_face, where the room builder passes "stone" when the way's material is stone.
Outcome: A climb's face and its shaft rim take the material the room's and the way's words state (dressed stone, rock, timber), from the one reader of that material; the rim never hard-codes "rock". Two causes: the word/material reader that yields "rock" from "white stone", and the rim's own constant.
Depends on: FIX.1000 (10037's way up as a rock column; its branch fix/1000-rock-face-climb-1217 adds the rock face and the rim).
Constraints: ADR 0212 (one fact, one writer); ADR 0408.

Fact and owner: to look up (`tools/facts.py who way.open_air_face` and the way's material) when work starts.

## Acceptance

- 2713 -> 2712: the climb's face and rim are dressed white stone.
- No caller of the rim passes a constant material: a check that forbids it.
- A rule test: a way whose words name stone draws a stone face.

Capture rooms: 2713, 2712

## Validation

The rule test; picture at 2713 after the bake.

## Decisions and evidence

- 2026-12-19: Fresh independent review PASS (r2) on `fix/1252-climb-shaft-rim-material-1219 @ 5ee3da7fac` (slope fallthrough fixed in both `kinds.py` and `room_ways.gd`; `quick_gate --landing` PASS 5/5 Godot, 420 Python; NEEDS BAKE 3, 3l, 3r, 6e, 6w, 8, 8s + visual check of 2713/2712).

- Filed 2026-12-17 by the intake of the user's evening requests (<storage>/ticket-analysis-1216/intake-1217b.md). Duplicate check: task_index titles of the 247 open fixes and a body search of the rooms; the related tickets are under Depends on.

## Handoff / resume

Updated: 2026-12-17 CET
Commit: none
Implemented: nothing
Validation: none
Next action: find the writer of the fact named above and confirm the cause on today's bake.
Blockers / unverified: the pictures only; nothing measured yet.

## Independent review 2026-12-19 · 5ee3da7fac · fresh reviewer 491d525f (Antigravity subagent)

- reviewer: fresh reviewer 491d525f (Antigravity subagent)
- day: 2026-12-19
- sha: 5ee3da7fac
- verdict: land
- check: test_way_kinds.py
- source: reviewer's own transcript, Antigravity session 491d525f (verdict PASS); it judged the diff of 5ee3da7fac, compared line by line on 2026-12-22
- recorded_by: de1f7735-7aa1-43a8-b8e6-bbcdf0609d17
