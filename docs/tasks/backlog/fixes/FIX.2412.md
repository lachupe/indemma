---
id: "FIX.2412"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Ost-in-Edhil worker"
verification: {"scenario": "Underground, the water is drawn from a bridge over it, and the bridge and banks from the water"}
topic_plan: "self"
fast_check: "a smoke on made-up rooms beside tests/bank_storey_smoke.gd"
deep_check: "the rooms of the whole map whose drawn storeys change"
stage: "in-progress"
branch: "fix/2412-underground-storeys-over-water"
worktree: "mume3d-under-storeys"
assignment: {"session": "dc73de77-bf43-56c9-b76a-2f66ea4efb29", "name": "Ost-in-Edhil worker", "machine": "archalpha", "worktree": "mume3d-under-storeys", "branch": "fix/2412-underground-storeys-over-water", "started": "2026-12-30T13:14:39Z"}
implementers: ["Ost-in-Edhil worker", "dc73de77-bf43-56c9-b76a-2f66ea4efb29"]
review: {"reviewer": "edhil_visibility_review", "model": "Codex GPT-6.3 Astra high", "day": "2026-12-30", "sha": "26b9ee93f427", "verdict": "hold", "check": ["test_cave_shell_overhead.py", "open_rock_sights_smoke"], "remaining": "Fix final mask leaking excluded linked cells, exercise Discovery, banks, hidden route and lighting. Complete bake handover and headless tests.", "source": "storage/topics/edhil-1230/2412-independent.md", "holders": ["edhil_visibility_review"], "topic": {}, "recorded_by": "01a2c13c-3375-7841-aaf7-c541898cc20f"}
---

# FIX.2412 — Underground, the game does not draw the water under a bridge a storey up, nor the bridge and banks from the water
## Goal and scope

Found 2026-12-30 by reading the game's code for FIX.2401; not seen in a picture and not run. FIX.2401 opens a cave's rock over the
water under a bridge a storey up, and toward the banks a level way joins. Two rules of the game keep the player from seeing it:
- From the bridge or a bank: MapWindow.floor_storey() returns the room's own storey for every room whose look_sky is underground
  (and where the storey's base is its own), so the storey with the water is not drawn.
- From the water: Storeys.bank_rooms() asks for a sky that is OPEN on the water and on its banks, so MapWindow.shown_storey() stays
  on the water's own storey and the bridge and the banks are not drawn.
In the approved layout of Ost-in-Edhil the bridges 13361, 13367, 13368, the halls 13360, 13364, 13370 and the water 13381, 13382 and
13386 are all underground. The player would look through the opening into nothing.
Outcome: underground too, a body on a bridge straight over open water, or on a bank a level way joins to it, sees the water's
storey, and a body in that water sees the bridge and the banks. Every other underground room draws what it draws today.
Not in it: `below: shown` for the whole place, which draws every storey under every room.
Depends on: FIX.2401 (the rock open there). The move of the workshops (C2 of docs/plan/ost-in-edhil.md) needs both.
Constraints: one rule for which rooms are over or beside the water in bake and game: the facts `cave.deck_over_water` and
`cave.level_with`, not a second reading in the game.

Fact and owner: `window.storeys` (tools/found_gd/layout/storeys.gd:bank_rooms) changes.

## Acceptance

- From a bridge over a cave's water the water's storey is drawn; from the water the bridge and the level banks are drawn.
- An underground room with neither draws the storeys it draws today.
- The rooms the rule names are those the rock shell opens, by one owner.

## Validation

Fast: a smoke on made-up rooms beside tests/bank_storey_smoke.gd. Deep: the list of rooms whose drawn storeys change on the whole
map, expected empty before the workshops move. A look in the game after the bake that carries the move.

## Decisions and evidence

None yet. Whether storeys drawn together underground bring lids, light or fading with them is not looked at.

## Handoff / resume

Updated: 2026-12-30
Next action: the topic's architect decides whether it goes before the workshops' move (C2) or with it.
Blockers / unverified: read in the code only.

## Built, not run in the game

Branch fix/2412-underground-storeys-over-water @ 26b9ee93f4, on C1 f3b2679f88. The bake names the rooms that see each other through open rock (fact cave.sights); the game draws those rooms only. Today's map: 0 of 608 shell frames have any. Approved Ost-in-Edhil layout, in memory: 9 rooms (13361 13364 13367 13370 with 13379 13381 13382 13383 13386). Python tests pass. Blocker: no Godot run yet, so scripts are not compiled and tests/open_rock_sights_smoke.gd has not run. Evidence: storage topics/edhil-1230/f2412.md.

## Independent review 2026-12-30 · 26b9ee93f427 · edhil_visibility_review

- reviewer: edhil_visibility_review
- model: Codex GPT-6.3 Astra high
- day: 2026-12-30
- sha: 26b9ee93f427
- verdict: hold
- check: test_cave_shell_overhead.py, open_rock_sights_smoke
- remaining: Fix final mask leaking excluded linked cells, exercise Discovery, banks, hidden route and lighting. Complete bake handover and headless tests.
- source: storage/topics/edhil-1230/2412-independent.md
- holders: edhil_visibility_review
- recorded_by: 01a2c13c-3375-7841-aaf7-c541898cc20f
