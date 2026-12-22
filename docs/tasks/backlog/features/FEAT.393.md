---
id: "FEAT.393"
kind: "feature"
status: "done"
priority: "P1"
area: "feature"
renamed_from: []
owner: "unassigned"
closed: "2026-12-16"
---

# FEAT.393 — Every hand-named model is drawn as told, the land shaped to fit (one hand row, check 1)
Area: models/placement (bake, hand layers, client)
Depends on: none (asset review step 1 landed in e49eae4dd); rides with FEAT.271 houses / special objects in one package
Owner: unassigned
Branch / worktree: plan on docs/hand-model-drawn-plan

## Goal and scope

A room or place a hand names a model for draws THAT model (or the model rendered for that place), at the told corner, turn and
scale, and the land is shaped to fit. Today a hand model can be dropped silently: the Tower Hills way station's installed L-wagon
(`icons_way_station_gamma`) shows the default hut, the palisaded woodmen village (`icons_village_palisaded_woodmen`) shows the icon.
Why (`~/mume/storage/blocks-1128/MAPEDIT229-fable.md` sections 3-4, review `docs/tasks/review/asset-management-2026-11-28.md`):
- four hand spellings, none authoritative: space/portal `model` res:// path (171 + 6), room `house_model` (258), space
  `stairwell_model` (17) in `data/overlays/layout_hand.json`, plus the 18 rows of `data/overlays/gems_hand.json` (piece + thing id);
- the front path cannot carry a place: `bake/building_fronts.py:129` HAND_KEYS = along, inside, width, depth; `:638` reads
  `hand.model`, which `fronts_of()` (`:164`) never passes; the client shrinks the model into the 6.35 x 5.08 box
  (`src/runtime/world/building_front.gd` stand()); `pick()`/`pick_house()` (`:268`, `:260`) choose by rule;
- the only path that takes corner/turn/scale (the socket) refuses: `bake/socket_bed.py:233-250` R10 (scale band 0.7-1.3, door floor:
  the way station needs 1.26), `tools/gem_spec.py:56` FILL_MIN 0.85 (it fills 77%), `bake/socket_fit.py` pre() R2/R4/R5; a refusal
  leaves the place's old drawing (`socket_fit.py:56` FAILED_KEEPS_OLD) and nothing fails.

### 1. One hand record: `data/overlays/models_hand.json`
One row per place, read only through `bake/hand_layers.py` (new layer `"models"`, `models(path)`; `ID_LISTS` holds its `id`):
- `id`; `where`: `{"room": "mume:N"}` (the model stands in that room's cell) or `{"way": "mume:N dir"}` (the front of an instance,
  today's portal `model`) or `{"space": "space:x"}`;
- `piece` (a key of `data/props/imported_pieces.json`) OR `thing` (`building:x`: the model rendered for that place, resolved to its
  installed piece through the things record's `models[].installed.piece`); `"built"` keeps the game's own shape (the one non-path
  `model` today, `space:inside-a-small-village`);
- place, each optional and each taken as told: `corner` (n/ne/e/.../nw, or `at` [x, y] units in the cell), `turn` (degrees),
  `scale` (number; absent = 1.0 for new rows); `fit: "front"` marks a migrated row whose place stays the bake's front box (today's
  look, see migration); `stands`: on / inside / over (house_model's "over its rooms");
- a gem or parts model (ADR 0088) is the same row plus a `socket` block holding today's gems_hand fields unchanged (`socket`,
  `gem`, `rooms` roles, `cells`, `base`, `share`, `replaces`, `parts`, `exits`, `landmark`); `hand_layers.gems()` becomes the view
  "models rows with a socket", so `bake/socket_bed.py`, `tools/gem_fit.py`, `tools/gem_spec.py` keep their row shape.
Migration (`tools/models_hand_migrate.py`, run once, output committed; `tools/place_by_hand.py` front_models() and its specs'
`model` keys write rows here from then on): the 177 `model`, 258 `house_model`, 17 `stairwell_model` and 18 gem rows become rows
with `fit: "front"` / `stands: over` / the socket block, exactly the placement they have today. No visible change, proven without a
bake: `tests/test_models_hand.py` resolves both spellings at the migration commit to {place: glb} and asserts them equal, and the
edge export's portal `model` (`src/shared/rooms/edge_ways.gd:918`) and `EdgeTable.building_models()` (`edge_table.gd:126`) read the
rows instead of the overlay keys. Then the forbidding test (principle 1, ratchet 0): no `model`, `house_model`, `stairwell_model`
key in `layout_hand.json`, `tools/place_by_hand/*.json` or `world_overlay.json` lines, no `gems_hand.json`, no res:// path in a row
(piece keys only; `tools/asset_names.py` resolves them).

### 2. Precedence: a hand row wins, the land is shaped, two refusals left
- Every picker skips a place with a row: `building_fronts.pick()`, `pick_house()`, `GATE_PICKS`/`TOWER_PICKS`, the house waves
  (`tools/house_waves.py` names_a_model() reads the rows), `bake/house_pads.py` lay() takes its `models` from the rows,
  `bake/mouth_choice.py` and `rules.json` picks, and the client's hash pick (`src/runtime/rooms/entrance_models.gd` chosen()
  draws the bake's recorded piece, never its own pick; `map_roof.gd:439` named_house_model() likewise).
- A row with a place goes to the socket stage as a hand gem (a `floor` socket on its room for `where.room`, an `away` socket in its
  named cell for a free-cell front, FEAT.349); fronts and pads leave it alone.
- Rules that stop refusing a hand row and become land work or a note in the row's `notes` (never `fails`):
  R10 band and door floor (scale as told; a door under its height is a note), FILL_MIN (note), R2/R4 (the bed grows past its cell's
  share into the neighbouring land, the neighbours' plates and floors held, as house_pads levels the drawn footprint plus a unit,
  ADR 0146), R5 (a way with no door of the model: the door point snaps to the nearest door, a note), R6 (stairs as today; past a
  climb a note). Cut/fill limits of the pad (`mouth_seats` fill_most/cut_most) do not apply under a hand row: the land is levelled.
- Left as refusals, only: "no ground" (the cell is off the map or another frame's: `mouth_land.UNLAID["land"]`, window off the map)
  and "in water" (R3, a room of water or a river under the footprint). Both are found by `tools/gem_fit.py` (extended to
  dry-fit every row) in `tools/quick_gate.sh`, so the branch, not the bake, is red. Data errors of a row (unknown room, piece,
  thing; R7, R8, R12) are found there too.

### 3. Check 1 "a named model is drawn"
One function, `bake/hand_models.py drawn_faults(rows, edges, seats, sockets, pieces)`, called at the end of the bake (after
`socket_fit.post()`, where the sockets' final rows exist) and by `bake/verify.py verify_hand_models(folder, expect)` beside
`verify_gem_thresholds()` (`verify.py:246`, the precedent). It reads the rows and the baked outputs: `edges.json.gz` portal `model`
and `models`, `mouth_seats.json` `buildings[key].model`, `surface.json` `sockets.list` (`drawn`, `scale`, `turn`, `centre`). Rule:
every row's piece is the piece drawn at its place; a row with a place is drawn within 0.25 unit and 1 degree of it at its scale; no
row is `drawn: false`. Fault text names the row, the stage and what it found. It asserts the rule over whatever rows exist, never a
room list (principle 2); its unit test uses fixtures.

### 4. Installed, placed nowhere (ADR 0152: report, never a block)
`tools/asset_names.py` (report-only, e49eae4dd) gains a section: pieces installed with a things record `decision: use` that no row,
rule or pick list names; printed in the landing summary as the change since the last release, exit 0 always. Landed already:
`tools/house_waves.py:318-329` no longer reads the look word "model" as a chosen model (e49eae4dd); it reads the rows after step B.

## Acceptance
- One hand spelling; the forbidding test is green at 0; the migration resolves every old place to the same glb.
- Way station (113719, its NW corner) draws `icons_way_station_gamma` at scale 1.0, wings on W and N, level land under 12.5 x 10.3 m.
- The woodmen village draws `icons_village_palisaded_woodmen` in the free cell north of 8896 (491,-71), its hidden way kept wall.
- Check 1 passes at the stage and at the release verify through the same function; gem.weathertop-crown (4951) looks as before.

## Validation
Unit tests per step below; `tools/quick_gate.sh` per branch. One package bake; post-bake captures (tools/verify_tickets.py):
113719 from the trail (way station), 8896 looking north (village), 4951 (crown, unchanged), one migrated front
(`space:a-hobbit-hole`, 6305497 north, unchanged).

## Steps (each a branch with its own test; A-D no bake, E the one batched bake)
- A. `hand_layers` `models` layer + migration tool + rows committed + equivalence test (old and new spellings, both read). Tools/data.
- B. Readers switch: edge export, EdgeTable, building_fronts (HAND_KEYS gain corner/turn/scale/piece; the row reaches lay()),
  house_pads/house_waves, entrance_models/map_roof, socket_bed via `gems()` view; delete the old readers; forbidding test.
- C. Socket stage takes hand rows: R10/FILL_MIN/R2/R4/R5 become land work or notes for a row, R3 and no-ground stay; gem_fit dry
  check over every row in quick_gate. Unit tests on fixtures (a told scale under the band lays; a row over a river refuses).
- D. Check 1 (`bake/hand_models.py`, stage call + verify call) + the unplaced-installed report. Then the two new rows (way station,
  woodmen) via their place_by_hand specs.
- E. One package with FEAT.271 work: bake, release verify, captures above.
Risks: the edge export is GDScript and the bake reads it, so B changes the bake's input (equivalence test is the guard); a bed past
its cell can move a neighbour's land (held plates, check on the final land R6/post()); 258 house_model rows ride the MapRoof path
(ADR 0146) and must keep `stands: over`; merges against FEAT.271 branches touching layout_hand (use tools/hand_merge.py).
Out of scope: one seat function for mouths and sockets (blocks B3/B11), the wish list from things records, the `target` check,
credits (ADR 0152: none), renaming pieces, retiring unplaced pieces, MAPEDIT.229's inside rooms.

## Decisions and evidence
- The user, 2026-11-28 (relayed by the coordinator): "Hand-named models are always drawn as told, or the model rendered for that
  place, with the land shaped to fit." Recorded as ADR 0151. An installed model standing in no room: "depends, usually its place is
  specified": report it, never block a landing (ADR 0152).
- Proposed ADR (0155, refines 0151, lands with step C): "A hand model row cannot be refused by a fit rule. Scale, door height, fill,
  share and door-to-way rules become land work or notes. Only no ground and water under the footprint stop a row, and the gate's dry
  check finds them on the branch; the bake never drops a hand model silently. There is one hand spelling, models_hand.json, keyed
  by piece key or the thing rendered for the place."
- Open for the user: (1) way station scale 1.0 (doors 2.06 m) or 1.26 (doors at height, 15.8 x 13 m, most of the cell)?
  (2) May the 258 `house_model` and 17 `stairwell_model` lines join the one row now (step B), or keep them a separate spelling until
  FEAT.271 ends? (3) A gem row that today fails and keeps its old drawing: should it now draw as told too, or only rows a hand made?

### The user's answers, 2026-11-28
- (1) Way station size: "It should take about 1/3 of a room in norther and 1/3 of the room in western direction. It can go into
  neighbours rooms for the depth of a side too." Read as: the L-wagon stands along the room's north and west sides, each wing
  about a third of the cell deep (about 5.3 of 16 units), and may reach into the north and west neighbours by a side's depth.
  The row's scale follows from that fit, not from 1.0 or 1.26; a door under its height is a note (step C).
- (3) "If we created a special model, it should be used, at least in the place we made it for." A gem row that fails today
  draws as told too (proposed ADR 0155 covers it).
- (2) The user asked what the 258 `house_model` / 17 `stairwell_model` lines are. Found: `cb401632f` (FEAT.271, 2026-11-23) wrote
  them by rule ("every open-land building gets a model by rule"), not by a hand. Proposed to the user: they stop being hand rows;
  the houses rule picks in the bake, and only real hand choices go into models_hand.json. The user, 2026-11-28: "Yes, please." and "Ok, do that in baking, may be run a check afterwards - what changed to double
  check." So: the 258 `house_model` lines leave the hand layer (the 17 `stairwell_model` lines are real hand choices from map
  edits, MAPEDIT.356/573 and the 11-07/11-14 batches: they stay hand rows); the
  houses rule picks those models in the bake (the same picks `cb401632f` wrote); only models a hand or a ticket chose stay as
  hand rows in models_hand.json. Proof: a dry equivalence check (place -> glb before and after, every place equal), and after
  the package bake a census of which model each house room draws, compared with the bake before (the user's "what changed").
  Runs after fix/house-pads-front-room (same file, one bake worker at a time).

## Handoff / resume

Updated: 2026-11-28 (plan only)
Commit: this record
Implemented: nothing (plan)
Validation: none yet
Next action: step A on a fresh branch from main
Blockers / unverified: woodmen R5 refusal reason may be stale (stays_wall() for hidden ways landed 11-22); confirm with gem_fit at step C

### Closed 2026-12-16
Closed on the user, 2026-12-16: "Yes, do as you said, close and put stuff on acceptance tab." Nothing to see in the game (test, tool or absorbed); see storage/branch-review-1216/topics-audit.md.
