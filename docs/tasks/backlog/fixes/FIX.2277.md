---
id: "FIX.2277"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "House kit partner"
review: {"reviewer": "fa24a7e5", "model": "gemini-neon", "day": "2026-12-29", "sha": "88a4a704a21e", "verdict": "land", "check": ["test_city_crowns.py", "test_homes.py", "test_old_tower.py"], "source": "storage/topics/house-kit-proofread-1229/review-FIX.2277-88a4a704a2.md", "topic": {}, "recorded_by": "unregistered"}
verification: {"test": "fornost_crowns and ring_houses have 0 stone or duplicate /glass rows; fallback anchor_cell uses component grid; battlement merlon clamped to span; ramshackle barn door aligns with door_foot; old_tower hull faces outward"}
topic_plan: "self"
fast_check: "test_city_crowns.py, test_homes.py, test_old_tower.py"
deep_check: "quick_gate.sh --landing"
implementers: ["85466093-9a85-4a40-b4b0-d794dca78c4d", "House kit partner"]
stage: "handed-over"
branch: "fix/2277-fornost-crowns-1229@88a4a704a21e4b08124c1e26c554839294ab2179"
worktree: "mume3d"
stage_note: "gate passed; independent review LAND"
assignment: {"session": "85466093-9a85-4a40-b4b0-d794dca78c4d", "name": "House kit partner", "machine": "archalpha", "worktree": "mume3d", "branch": "fix/2277-fornost-crowns-1229@88a4a704a21e4b08124c1e26c554839294ab2179", "started": "2026-12-29T11:03:02Z"}
---

# FIX.2277 — Fornost and ring houses: upper windows are drawn as stone; a ramshackle barn's door may stand outside its wall
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- Upper window `/glass` placements in `data/house_kit/fornost_crowns.json` and `data/house_kit/ring_houses.json` stay `part="blind_glass"` / `material="glass"` with zero duplicate keys (`test_city_crowns.py`).
- `build_fornost_crowns()` uses the component-grid fallback anchor when `_whole_cells` returns `None`, and `_battlement()` clamps merlon width to the run span (`test_city_crowns.py`).
- Ramshackle barn doors, windows, chimney sides, hinge, and hall follow `Build.front` and align with `door_foot` (`test_homes.py`).
- All hull faces in `data/house_kit/shells/tharbad-ruined-tower.json` wind outward (`test_old_tower.py`).

## Validation

Named checks: test_city_crowns.py, test_homes.py, test_old_tower.py
Gate: quick_gate.sh --landing on fix/2277-fornost-crowns-1229 @ 88a4a704a21e4b08124c1e26c554839294ab2179 PASSED in 53 s (3/3 smokes, 0 cached; 24 python modules; needs bake 8g/8t).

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

## Cause

House kit partner, storage/topics/house-kit-proofread-1229/findings.md. HKP-S5-1 confirmed in the data: 29 window panes in fornost_crowns.json and 8 in ring_houses.json carry material stone (tools/house_lab/city_crowns.py: stone_to turns upper glass rows into base_course). HKP-S5-2 (homes.py _ramshackle() keeps the door on one side while laid() turns the house) and S5-3 are not confirmed yet. Fornost's crowns belong to the Fornost session.

## Independent review 2026-12-29 · 88a4a704a21e · fa24a7e5

- reviewer: fa24a7e5
- model: gemini-neon
- day: 2026-12-29
- sha: 88a4a704a21e
- verdict: land
- check: test_city_crowns.py, test_homes.py, test_old_tower.py
- source: storage/topics/house-kit-proofread-1229/review-FIX.2277-88a4a704a2.md
- recorded_by: unregistered
