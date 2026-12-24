---
id: "FEAT.739"
kind: "feature"
status: "open"
priority: "P1"
area: "feature"
renamed_from: []
owner: "House kit"
verification: {"scenario": "The dike runs unbroken round Bree at full depth, the bridge 117068 spans it, every road exit still meets, the hedge stands on the dike's inner lip and is open at the bridge"}
topic_plan: "self"
fast_check: "tests/test_town_hedge.py, test_gate_assembly.py, test_gate_tower.py, test_overlay_check.py, test_specs_apply.py"
deep_check: "offline lay of every frame before and after: only space:bree differs; ring_view pictures on the rented machine"
implementers: ["1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a", "House kit"]
stage: "in-progress"
branch: "fix/bree-iron-gate-739-1224"
worktree: "mume3d-bree-gate-739"
assignment: {"session": "1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a", "name": "House kit", "machine": "archalpha", "worktree": "mume3d-bree-gate-739", "branch": "fix/bree-iron-gate-739-1224", "started": "2026-12-24T18:19:25Z"}
---

# FEAT.739 — Bree's outer line: the living hedge about 5 m high, a stone wall at the east gate, a timber wall at the west gate
## Goal and scope

Request: the user, 2026-12-23: "Bree city walls may be improved in visuals btw"; "Start with A on the hedge, i guess"; "2 yes!" to a hedge about 5 m high with an open gap at the bridge; "3 Yes" to a stone wall at the east gate and a timber wall at the west gate; "Ok, bree does NOT have to be fully straight - keep it more irregular."; "the bridge goes south, over the dyke, but the dyke should go around the city"; on moving the road rooms: "Whatever you as as useful!"
Outcome: a closed dry dike 3.6 m deep round Bree, the great hedge on its inner lip, stone wall at the east gate, timber wall at the west gate. Road rooms 117070, 117067, 117065, 117066 half a cell wide and the bridge 117068 moved half a cell east, one cell wide (variant C). No other town changes.
Constraints: no exit and no portal changes; the stone wall keeps its length; hidden ways stay hidden; hand moves only through tools/place_by_hand.py.

Fact and owner: no new fact; the dike's line is stated in data/overlays/layout_hand.json `earthworks`, dug by bake/side_pieces/frame_earthworks.py

## Acceptance

- The dike runs unbroken round Bree at 3.6 m: `frame_land.dike_faults` reports nothing for space:bree but the causeways it states.
- The bridge 117068 spans the dike; the hedge is open there.
- Every exit of the five road rooms still meets its neighbour; no other room stands in their new cells.
- The hedge stands on the dike's inner lip; its cut ends show leaves and no dark cap.
- An offline lay of all frames before and after differs in space:bree only.

## Validation

tests/test_town_hedge.py, tests/test_gate_assembly.py, tests/test_gate_tower.py, tests/test_overlay_check.py, tests/test_specs_apply.py; pictures of the ring on the rented machine. A bake, the gate and `place_by_hand.py check` against a baked map follow before landing.

## Decisions and evidence

House kit chose variant C (the measured table in the review folder's bree-line.md): A and B leave no full ditch beside the road.

## Handoff / resume

Updated: 2026-12-23
Commit: branch feat/bree-outer-line-1223
Implemented: hedge, walls, gates; variant C applied with the bridge 117068 one cell wide at x 248.0 to 249.0 (its 7 m deck runs through the room's middle); 120214 reaches east to 248.75 under the south end, and a stated landing (`landings` in the earthworks) keeps the ground whole under the north end beside 117067; a side half over the dike is the dike's; the gate's stone slabs; leaves on the hedge's cut ends
Validation: measured on the committed data: both deck ends at 0.6 on every sample across the deck, dike 3.6 m deep beside the landing; the text check is clean and the bake folders, layout, city ring, hedge, earthworks and overlay suites pass on the merged tip; town hedge, gate, city ring, earthworks, side, overlay and all layout Python suites pass; offline lay of 1179 frames differs in space:bree only, no failure there; dike 3.6 m on the whole ring but the west road's causeway
Next action: the .import files of assets/house_parts/bree_line and data/render/model_stand_ins.json, made with Godot; pictures of the ring with ring_view.gd, the gate, the bake
Blockers / unverified: no bake yet; no picture of the new bridge, slabs and cut ends; nobody has walked the bridge in the game; the `landings` rule in overlay_schema.gd, the crown's piece materials and check_bridge() have not run in Godot; tests/test_model_stand_ins.py stays red until the stand-in rows are made; the outer half metre of the deck's north-west corner lies over the landing's steep edge

## The dyke rings the whole city

The user, 2026-12-23, on the draft bree-hedge-A.png: "The bree image \"fixes\" one thing - the bridge goes south, over the dyke, but the dyke should go around the city". Today the dyke starts under the bridge 117068 and runs round the south and west only; the north-east, north and north-west are missing. It becomes a closed ring, the hedge on its inner lip.

## The user's answers 2026-12-23 evening

Moving the road rooms 117070 and 117067 east so the dyke closes: "Whatever you as as useful!" -> half a cell east (bree-line.md), no exit and no portal changes. Length of the stone wall: "I dont know. SO bree does have a stone wall in the lore?" -> House kit's ruling: it stays as built, since 120214 and 120219 say it stretches "far both north and south"; The Lord of the Rings itself names only a deep dike with a thick hedge and gates, the stone wall is MUME's.

## Iron gate's leaf and opening, 2026-12-24

test_door_fit was red on main after nb1233 at Bree's iron gate 120214 west | 120219 east: the ring wrote every cut as open though the hung leaf is arched, and the leaf's depth was held against a piece the assembly replaces. Cure on fix/bree-iron-gate-739-1224 @ 76129814f2: the cut takes the form its leaf was measured with; every assembly's leaf is measured; Bree's west leaf is square again. Reviewed LAND, landing gate passed on the rented machine. The next bake changes three rows: Bree east, Harlond 1122|1607, Forlond 146|1752. Until then test_misfit_leaves_stay_under_the_ceiling is red for Bree east.
