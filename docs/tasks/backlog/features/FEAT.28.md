---
id: "FEAT.28"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
legacy_id: "FEAT.28"
owner: "unassigned"
closed: "2026-11-02"
---

# FEAT.28 — Review and redo the procedurally built props: a list with descriptions and generation prompts
## Goal and scope

The user, 2026-10-14: check and redo all or some of the procedurally generated props ("grains, pools etc"),
starting from a list with descriptions and prompts.

Many props are built in code from boxes, cylinders and spheres rather than models: the 96 `build_*` kinds in
`src/runtime/bodies/object_view.gd` (well, hearth, hay, trough, flowers, mushrooms, boat, cart, pool, cocoon, nest,
roots, crystals, rubble, cattails, heather, gorse, stalagmites, fountain, bread oven, produce, apothecary shelf,
pews, bunk, mine cart, cauldron, hut, frontages, bridges and decks...), the ground patches and bits of
`src/runtime/world/place_cover.gd` (snow, frost, puddle, mud, slime, ash, blood, moss, leaves, stones, bones, twigs,
grass), and smaller primitive pieces in `town_model.gd`, `smial.gd`, `portal_icon.gd`, `terrain_dressing.gd`,
`room_trees.gd`, `room_doors.gd`, `shape_library.gd`.

Deliverable 1: an inventory, one row per procedural kind:
- kind, builder (file:function), how many rooms use it (from the props layers/readings), where it is triggered
  (words, flags, rules) and two or three example rooms;
- verdict: keep (reads fine as is), improve in code, or replace with a generated or pack model;
- for a replacement: a description and a generation prompt in the house style (muted Tolkien look, one object
  per picture, the size from docs/model-sizes.md), following docs/meshy.md's "How to use an entry" and the
  picture-first route; Tripo P1 where Meshy crumples detail (docs/tripo.md);
- a check whether an installed pack already has a fitting model (docs/packs-wanted.md, the pack lists).

Deliverable 2, after the user has picked rows: generate and wire the chosen replacements in batches, the cost
said and confirmed before every paid step.

Related: Y.13 (prop stand-ins from the readings), 3.8 (retone textured props), 3.10 (missing props), A.6/A.7
(anachronisms and low-quality models), A.10 (lamp), FIX.120 (wall sets drawn as one piece).

## Acceptance

- The inventory exists as a table (docs/props-procedural-review.md or similar) covering every procedural kind,
  with use counts and example rooms, and the user has marked the rows to redo.
- Each redone kind is drawn from its new model or improved code in its rooms, its reason (seeded, read, hand
  placed, observed) unchanged, and the user has looked at it in the game.

## Validation

Inventory: a script or census whose counts can be rerun. Replacements: props_smoke and the focused smokes of the
kinds touched, then the user's look in the game (off-screen pictures only on request).

## Decisions and evidence

Requested by the user 2026-10-14. 2026-10-15 the user: "We have lots of new images for quite some things. Some of
them were obviously props, like table, chair, wells, pools. Check our procedurally generated props. I recall seeing
relatively ugly crops or grains and pool. So maybe we can replace at least some of the most used stuff, based on the
images already generated." Done that night by night-props3 (branch feat/props-from-images); the coordinator's
steering the same night: several models to a field or a pool, imported models before generating, wells.

### Usage census (adra.xml, the shipped layers, 2026-10-15)

`tools/props_census.py` over the full dump of `tests/props_golden_smoke.gd --dump` (rerun: the commands in the
script's docstring; dump kept in storage/night-2026-10-15/props3/). 29,991 rooms, 15,666 holding props. Rooms per kind
before this change, and what drew it (BUILT = RoomObjectView shape; M = installed Meshy model; K = pack piece):

| kind | rooms | drawn by (before) | verdict |
|---|---|---|---|
| rubble | 1150 | BUILT heap of 9 boxes + M stone heaps + M boulders | keep for now: the models beside it carry it; the only block-pile models sit on a paved base |
| table | 813 | M trestle / plank table | already a model |
| bed | 549 | M box bed | already a model (the coordinator's "code-built bed 500" is not so) |
| shelf | 531 | M alchemy shelves (4) | already models |
| chair | 425 | K dungeon toy chair + M temple chair | **replaced**: new oak chair + temple chair |
| cobweb | 408 | BUILT | keep: thin and lacy, Meshy crumples it (docs/model-fit-audit.md) |
| lamp | 394 | M rustic post / lantern post | already models |
| hay | 374 | M haystack + M stook | already models |
| hearth | 322 | M stone hearth + BUILT fire | already a model; the built fire is the live flame |
| spring | 309 | K stones + K reeds, no water | **improved**: a small rock-rimmed pool (the pool model) |
| torch | 308 | M sconce | already a model |
| reeds | 303 | K reeds + BUILT cattails | keep (cattails thin) |
| crops | 248 | K Kenney toy wheat x4 | **replaced**: six wheat patches + a stook |
| wall_painting | 243 | BUILT frame | keep (reads as a framed picture) |
| counter | 218 | K dungeon toy table stretched 1.8x (4.8 m long) | **replaced**: plank shop counter |
| stalagmites | 213 | BUILT cones | candidate: no fitting model (the mossy spires are garden rock); a cave picture + 15 credits |
| rug | 188 | BUILT two flat boxes | candidate: a picture + model (21 credits) |
| trough | 182 | M wooden trough | already a model |
| tool_rack | 135 | BUILT rack + K pick | candidate (the outpost racks are weapon racks) |
| well | 112 | M rustic well / low well / roofed stone well | already models; the built well is only a door's furniture fallback |
| stone_blocks | 106 | BUILT + M block piles | keep |
| fountain | 103 | K Kenney basin + BUILT jet | candidate: the item picture "large grey fountain" fits, but its water arcs would become shards; edit the jets out first (3-6 credits) then 15 |
| landing | 99 | K planks, BUILT barrel, K bucket | **barrel replaced** by the barrel kind's models |
| wall_relief | 87 | BUILT | keep |
| crystals | 84 | BUILT, coloured by the words | keep (the kit crystals are glowing red/cyan) |
| pool | 73 | BUILT 3 discs + 6 pebbles | **replaced**: rock-rimmed pool + reeds, tuft, lilies |
| hanged | 67 | BUILT | keep |
| smithy | 62 | K anvil, BUILT barrel, K hammer | **barrel replaced** |
| bunk | 61 | BUILT | candidate (orc bunks only for orcs) |
| cocoon | 56 | BUILT | keep |
| mailbox | 47 | BUILT US letter box with a red flag | **replaced**: post office pigeonhole rack |
| nest, beehive, rope, corpse, pews (32) ... | < 45 each | BUILT | pews **replaced** by two settles; the rest keep |

### Pictures and models that already existed

- Picture library (data/images/library.json, 388 then): things/props/* already used (haystack, sheaves, plank bench,
  settle, trestle table, box bed, crate, cage, roots, statues, torch post/sconce, notice board, gallows, gibbet,
  headstone, boulder, huts); troll/orc props used for those cultures. No pool, crop, chair or counter picture.
- Item pictures (assets/items/generated, the codex run, 902): prop-like ones are "dark pool", "mail box", "stone well",
  "large grey fountain", "bale of hay", "bale of wheat", "wheat cereals", "barley" (sheaves lying down), "stool",
  "small wooden table", "bench", "sturdy bed", "large/oak barrel", "wooden/simple/cedar chest", "bookshelf",
  "weapons rack", "street-lamp", "lantern", "candlestick", "sack of flour", "cabbage", "turnip". Used: dark pool, mail box.
  Not used: the stone well (wells are models already; a plain unroofed variant would be 15 credits), the fountain
  (see above), the bales and sheaves (hay and its stook are models already), stool/table/bench/bed/barrel/chest (kinds
  that are models already).
- Installed models not in any rule (data/props/imported_pieces.json, 555 pieces; about 240 named by no rule; most are
  tree/rock/stair/entrance variants used from code). Prop-like and unused: rustic_cauldron_fire,
  outpost_cauldron_tripod_fire, arcane_cauldron_trivet (tried for the cauldron over a fire; dropped: no live flame,
  props_smoke wants the FireView), single_counter_bar_timber (an L-shaped bar counter: a tavern counter candidate),
  single_fountain_lion_head (a wall fountain), single_stool_timber, alchemy_stool_a/b, rustic_wheelbarrow,
  arcane_handcart_small, decor_straw_bundle, decor_basket_wicker, rustic_drying_rack_leaning/long, the dungeon and arcane
  crystal clusters (glowing red/cyan/purple), towers_rock_spire_* (mossy garden spires), forest_mushrooms_purple/yellow.
- Packs: EmacEArt (installed, gitignored) has SweetFlag reeds, a vegetable-patch fence, a field tile, stools, a stove,
  shelves and a bed not registered in TownKit; Kenney naturekit has lily pads (used) and only wheat stage B and corn.
  manual_downloads/ and storage/meshy-community hold buildings, a wagon of stones, a chest lid and signboards: nothing
  for fields or ponds.

### What was done (credits: 93 of 237; balance 144 after)

| kind | now | from | credits |
|---|---|---|---|
| pool (73) | Pool_Rock_Rim 2.2 across set 0.2 into the ground (water at ground level, rocks ~0.5 up), two K reeds, M rustic grass tuft, K lily large + small; murky the same dyed b4bc94; frozen the built ice alone | item picture "dark pool" -> meshy-t2 | 15 |
| spring (309) | the same rim at 1.3 across, 0.12 sunk, with its stones (smaller, beside) and two reeds | same model | 0 |
| crops (248) | six Crops_Wheat_Patch (1.1-1.25 across, ~0.8 high, turned unlike) in two rows + M made_sheaves stook, dyed f3d98f as the hay; corn/maize the Kenney corn undyed | new picture things/props/crops-wheat-patch (6) -> meshy-t2 (15) | 21 |
| mailbox (47) | Mailbox_Pigeonholes 1.2 high | item picture "mail box" -> meshy-t2 | 15 |
| chair (425) | Chair_Plain_Oak or the temple chair, 0.95 (the dungeon toy chair gone; the throne still uses it) | new picture things/props/chair-plain-oak (6) -> meshy-t2 (15) | 21 |
| counter (218) | Counter_Plank 0.95 high (~2.2 long) | new picture things/props/shop-counter (6) -> meshy-t2 (15) | 21 |
| smithy (62), landing (99) | the barrel kind's models (rustic / arcane barrels) at 0.96 | installed kits | 0 |
| pews (32) | two M made_settle 1.1 high stretched 1.6, backs to -Z | installed kit | 0 |

Catalogue data/props/meshy_kits/props-from-images.json (assign empty: written by hand in rules.json, listed under
`assigned_by_hand`), models in assets/props/meshy-from-images/, provenance pack meshy-props-from-images-2026-10-15,
jobs storage/meshy/props3-*. Fallback: a piece may name `built` (MapProps.place()): where its model does not load the
built shape stands instead (pool, mailbox, the smithy's and landing's barrel, the pews). Placement rules (place,
footprint, max, words) unchanged; props_golden_smoke passes unchanged (what each room holds is the same).

Not done: the well (models exist); stalagmites, rug, tool rack, bunk, fountain (candidates above, about 15-21 credits
each); the throne's chair; ContainerView's barrel stand-in still the dungeon barrel.

## Handoff / resume

Updated: 2026-10-15 Europe/Berlin (night-props3)
Status then: needs-verification (offline: nothing seen in the game). Look at, per replaced kind (map ids of adra.xml):
- pool: 751 Dark Chamber, 788 Damp Cave, 1625 Havens Park, 3182 A Pond; murky 15062 A Spring in the Plains, 9238
  Cavern; frozen 119350 In the Shadow of the Misty Mountains (built ice). Is the rim too high on a paved floor (Havens Park)?
- spring: 108, 483, 502 (any spring); crops: 456 Wild Wheat Field, 1343 A Golden Field, 930 Overgrown Farmlands,
  706 A Backyard Garden; corn 1345 A Corn Field.
- mailbox: 1751 Post Office, 1633 The Courier Service, 3883 Post Office.
- chair: 778 Roadside Alehouse, 581 Shepherdess' Home, 126 Inside a Hunter's Cabin; counter: 2 Craftsmen's Shop,
  12 Cobblers Market, 110625 Amber Inn; smithy barrel: 8012 The Rivendell Smithy, 2438 The Forge; landing: 709 On a
  Dock, 1618 Fishing Pier; pews: 1596, 2086, 3778.
Tests: meshy_looks_smoke check_from_images() (each model loads, sizes, pieces, the frozen/murky looks, the `built`
fallback); quick gate on adra.xml PASSED (props_smoke, props_golden_smoke, meshy_looks_smoke, architecture_smoke).
Next: the user's look; then the candidates above if wanted.

## Review 2026-11-02

The user's look (tools/verify_tickets.py review page): approve.
