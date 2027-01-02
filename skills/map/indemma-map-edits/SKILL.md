---
name: indemma-map-edits
disable-model-invocation: true
description: >-
  Move, size or house rooms by hand in Indemma (MAPEDIT tickets, hand specs, place_by_hand, mapedit batches, lines of
  closed sides, a player's #createticket, undo of a map edit, a before/after look). Use for any MAPEDIT ticket, "move
  this room", "make these rooms one house/space", "close this side", a spec in tools/place_by_hand/, or to undo or
  trace a hand line.
---

# Map edits

Runs: an Opus subsession in its own worktree for a briefed batch (higher effort when the cause is unknown or a rule changes) ([agent workflow, "Fresh agents and models"](../../../docs/agent-workflow.md#fresh-agents-and-models)).

Commands, examples and traps: docs/manual/map-edits.md (the script header of `tools/place_by_hand.py` has every field). Policy: docs/agent-workflow.md, "Small map edits in batches".

Owners this touches (ADR 0212, `tools/facts.py who`): `room.hand_position` (tools/place_by_hand.py apply; a move through `place_by_hand.py move`), `hand.read` (bake/inputs/hand_layers.py), closed sides (tools/side_kinds.py, the one writer of sides_hand.json). Never write a hand file by its own path from a new tool.

1. Worktree branch, then `tools/worktree_setup.sh` (else "geo failed (2)"). Pick up the MAPEDIT ticket(s) via `indemma-task-records` (`python3 tools/task_index.py pickup ID [ID...] --branch=BRANCH`: sets `in-progress`, records session name, worktree and branch, and assigns `owner`). The coordinator lands and bakes; no `preview_bake.sh` (method 11-25: sessions code and push). Never write `data/world_overlay.json` or `found.json` from a worktree.
2. Read the ticket's rooms and words, both rooms of each exit; layout follows the exits (a room sits where its ways lead).
   For layout changes, [check the affected relationships](../indemma-looksmaxing/references/read-and-study.md#connect-facts-before-choosing-assets)
   before placing rooms. Include sightlines across closed sides and grade changes along the return route.
   A ticket that asks for a model ("we need a model here", a named building or thing no installed piece draws): indemma-request-model
   adds the row with this ticket as its ticket and the ticket gets a `Waits on model: <thing id>` line; do the room's layout now;
   the model is made, installed and placed into this room through that row, and the ticket is judged once it stands there.
3. Copy a close spec (`tools/place_by_hand/farm_house.json` fields, `grey_havens.json` a whole one); every `evidence` says who, when, why and "Undo: drop this line". No `was`: the tool reads each base itself.
4. `tools/place_by_hand.py check --drift SPEC`, `apply SPEC --dry-run`, then `apply SPEC`, then `check SPEC`. A space line edits only the keys it names (FIX.681); `"replace": true` rewrites the record. An apply that leaves any room of the map newly lost or on another puts the layer back and exits 1, naming both rooms and the spec that placed each (docs/manual/map-edits.md "One room, one place"): move one of them, or inside a space give the room over another an elevation a band apart (a storey only for a really stacked place: a tower, a cave, a room under a deck; never to raise an outdoor room, ADR 0018; truly stacked outdoor up/down rooms: ADR 0203, not yet relied on by hand specs until FEAT.445), or a bridge's `over`.
   A room that already stands and only moves (one west, half a cell, a block of rooms): `tools/place_by_hand.py move ROOM
   --to=X,Y --evidence="the user's words" --dry-run` lists every row tied to the old cell or the room, each with an id
   (river:RV.1#3, portal:<space>, side:8467.W, reading:8469.waterfall, land:LE.1, heights:HS.9; FIX.791 step 8,
   tools/hand_move.py). Decide each one from the user's words: `--carry=ID,...` (moves with the room), `--keep=ID,...`
   (stays where it is), `--drop=ID,...` (removed); `--carry=all` for the rest. An undecided tie refuses the move: there is
   no default (the user, 2026-12-02: "this might not always be desired"). The evidence records every choice. Never move a
   room by editing its `at` alone, nor write a place into the layer past the tool.
5. Several specs: `tools/mapedit_batch.py run SPEC... --trial --no-captures --out=../storage/mapedit-batch/NAME` (drift, proofs, apply, check, `review.html`); a clean checkout only.
6. Closed sides: `tools/side_kinds.py --add-line` (manual section). A player's `#createticket`: `tools/finds.py` files it as a MAPEDIT ticket.
7. Proof nothing else moved: `tools/space_dump.gd` / `tools/room_fingerprint.gd` with `--against` (tests-and-gates "The proofs"); `tests/test_specs_apply.py` applies every spec offline.
8. Judge the WHOLE room against the user's words (every side, the floor, the look), not only the line you wrote. A call left to the user goes through `python3 tools/task_index.py block ID --question="..."` (task-records step 8), never as a loose "Question:" in prose.
9. Gate and hand over: gate-and-hand-over. Captures only off screen and as CAPTURES allows (`geo.gd ... render`, pictures in `../storage/`).
