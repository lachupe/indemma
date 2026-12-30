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
review: {"reviewer": "edhil_visibility_review", "model": "Codex GPT-6.3 Astra high", "day": "2026-12-30", "sha": "c6b9c7c42ab8", "verdict": "land", "check": ["test_cave_shell_overhead.py", "open_rock_sights_smoke", "graded_hall_smoke"], "source": "storage/topics/edhil-1230/2412-resolution.md and storage/jobs/gate-fix2412-3.log", "topic": {}, "recorded_by": "01a2c13c-3375-7841-aaf7-c541898cc20f"}
implementers: ["Ost-in-Edhil worker", "dc73de77-bf43-56c9-b76a-2f66ea4efb29"]
stage: "handed-over"
branch: "mapedit/edhil-workshops@5a45d561bf"
worktree: "mume3d-under-storeys"
stage_note: "Lands only inside the joined branch mapedit/edhil-workshops with MAPEDIT.1813, FIX.2401, FIX.2408 and FIX.2412, in the next normal package. Reviewed: land. Gate passed, handover_check ok. The look in the game after the bake is still open."
assignment: {"session": "dc73de77-bf43-56c9-b76a-2f66ea4efb29", "name": "Ost-in-Edhil worker", "machine": "archalpha", "worktree": "mume3d-under-storeys", "branch": "mapedit/edhil-workshops@5a45d561bf", "started": "2026-12-30T21:47:07Z"}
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
Commit: branch fix/2412-underground-storeys-over-water @ 0fcf8d0fcb29, on FIX.2401's f3b2679f88
Implemented: the bake names the rooms that see each other through open rock (fact `cave.sights`, ADR 0610 rule 4); the game draws those
rooms only. The review's mask leak is corrected: a room not to be shown keeps its own cells dark beside a shown one.
Validation: the bake's rule, map and header comparisons in Python (<storage>/topics/edhil-1230/f2412.md). Nothing run in the game.
Next action: the reviewer's release, then the one Godot run of <storage>/topics/edhil-1230/f2412-run.md.
Blockers / unverified: the scripts are not compiled, tests/open_rock_sights_smoke.gd has not run, no picture.

Bake (rules 8.2 and 8.5), only in the same normal package as FIX.2401:

- Steps woken: 7k by its own change (270 s, the full cost in docs/current/bake-steps.md). 5 and 6c hold rooms.py as code too and FIX.2401
  wakes them already, at the costs in that ticket. The branch adds no step and no time to that bake. No Godot step reaches a script changed here
  (4.4): tile_store.gd, which step 8t reaches, is as on main.
- Outputs that must stay equal: everything FIX.2401 leaves equal, and on today's map cave_shell.bin too against FIX.2401's: the header rows
  of all 608 frames, made from the same kept inputs with the code before and after, are equal byte for byte, and no code of the tiles differs.
- Outputs that change: none on today's map. Once a layout has such rooms: the key `sights` in that frame's header row.
- No new file, store, stamp, cache or input (8.3); the key is in docs/current/bake-steps.md (8.4).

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

## Independent review 2026-12-30 · 2491f04c3a36 · edhil_visibility_review

- reviewer: edhil_visibility_review
- model: Codex GPT-6.3 Astra high
- day: 2026-12-30
- sha: 2491f04c3a36
- verdict: land
- check: test_cave_shell_overhead.py, open_rock_sights_smoke
- source: storage/topics/edhil-1230/2412-resolution.md and storage/jobs/gate-fix2412-2.log
- held_by: edhil_visibility_review
- answers: Linked mask excludes occupied unknown rooms. Both banks, water, deck, lighting and hidden ways tested. Corrected fixture and array casts. 608 frame comparisons matched. Gate passed in 378 s, 44 Python modules and 13 headless tests including scripts_compile_smoke and open_rock_sights_smoke. Check approaches visually with C2 after normal package.
- recorded_by: 01a2c13c-3375-7841-aaf7-c541898cc20f

## Decisions and evidence

2026-12-30 18:20: tip c6b9c7c42a (main 6ae8089e0b merged in). Gate passed, 14 of 14 Godot tests and 44 Python modules, handover_check ok. The merge with MAPEDIT.1625 keeps rooms reached by a way apart from rooms seen through open rock; graded_hall_smoke holds both. Lands with FIX.2401 in one package; needs the normal bake (5, 6c, 7k). Not seen in the game yet.

## Independent review 2026-12-30 · c6b9c7c42ab8 · edhil_visibility_review

- reviewer: edhil_visibility_review
- model: Codex GPT-6.3 Astra high
- day: 2026-12-30
- sha: c6b9c7c42ab8
- verdict: land
- check: test_cave_shell_overhead.py, open_rock_sights_smoke, graded_hall_smoke
- source: storage/topics/edhil-1230/2412-resolution.md and storage/jobs/gate-fix2412-3.log
- recorded_by: 01a2c13c-3375-7841-aaf7-c541898cc20f
