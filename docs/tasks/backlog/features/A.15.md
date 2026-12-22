---
id: "A.15"
kind: "feature"
status: "superseded"
priority: "P2"
area: "assets"
legacy_id: "A.15"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "6170-6331"
closed: "2026-10-29"
---

# A.15 The Meshy community batch's follow-ups

## Current triage

Priority follows current geometry/presentation focus; review the dated scope before implementation.

Evidence: Legacy source retained; implementation and remaining scope not independently rechecked.

## Acceptance and validation

Resolve the observable requirement below against current contracts; retain focused contract/behavior verification and explicitly report visual/live omissions.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 6170–6331

- **A.15 The Meshy community batch's follow-ups** (F H · U M · I M · C M) *the user, 2026-10-06/07: "Process all of
  them"; archive: handovers/handover-2026-10-07/meshy-batch.md (git tag docs-archive-2026-10-21), docs/meshy-kits.md*. Landed: the rustic kit, the stairs, ten prop
  kits, five single props (the floral archway came back broken from the remesh and was removed, 2026-10-07), eight creatures, the weapon sheets, the Shire's hobbit-holes, the entrances (FEAT.7); on 2026-10-07/08 the second batch's "Import first" group (with 30768610), the hobbit homes outside the Shire as small models (ae165641), the Tripo crate beside the rustic one (f24e279a; a wide crate held to the kind's footprint, 3a60def3), and our own way kit (FEAT.12, cd6deff2). Left:
  - **The two models the user asked for on 2026-10-08** (a cap of 150 credits for the two; 21 spent, the balance
    6,683 to 6,662): the bigger dark tower is made (MAPEDIT.16 item 2; branch meshy-two); the two-sided dwarven
    open archway was NOT generated because it exists: `assets/wallkits/dwarven/gate.glb` is an open archway carved on
    both faces, and what stands shut is the stone leaf hung in it (U, "The outdoor doors"; entry 15 of
    docs/meshy-generation-list.md has the evidence). Left: the user's look at the tower; the leaf rule (U).
Done 2026-10-08 (history in docs/history/todo-done-2026-10.md): img.py merges the index (branch models); measured with tools/model_usage.gd (the user: "all the new props imported, new kits, the hanging props, new mobs - are they all assigned and in use?"): 232 of 451 imported pieces drawn, the rest put to use by their kinds, held by tests/meshy_looks_smoke.gd.
  - **Statues by who and state, 2026-10-08** (90 credits; docs/meshy-generation-list.md entry 20): the `statue`
    kind's `facets` (MapProps.faceted()) choose a dwarf lord, an elf, a king, a stone troll, a bear, the orcs' totem
    or a plain hooded figure, whole, broken or fallen (the last two cut from the whole model in Blender), by the
    room's words, else the makers' culture, else the place's state; 36 prominent statues keep the built shape and
    wait for the user (their quotes are in entry 20). *Left:* a look at them in play; the statue rule's false rooms
    (trees "like statues", mobs' lines); Moria's coloured stone (every dwarf statue is grey granite).
  - **Follow-ups, 2026-10-08:** a place's model file is drawn half way into the land's palette
    (PortalIcon.model_material(), MODEL_OWN_COLOUR 0.5: Bree's turf was a bright pasted tile); the hay is dyed
    straw-gold (`tint` on its pieces); the hollow-tree rule skips rooms that are the inside of a tree or a flet. A
    headless probe of real rooms found every new wall prop facing right (the notice board, torch, huts and stele to
    the room; the settle's back and the bed's head to the wall). **The statue: of 193 statue rooms the texts name a
    king in 1**; by the words near "statue": dwarves or Mahal about 39 (Moria: "stalagmites ... carved into statues
    depicting Mahal"), broken or fallen 34, trolls and other evil 15, warriors 14, elves 14, beasts 11, a man or a
    figure 3, a hobbit 1, unnamed 46, no statue word 15: the one king of Arnor is wrong in most; the user's to
    decide what to make (a plain weathered figure as the default, and looks by word: dwarf, broken, troll, elf).
  - **Bree, 2026-10-08** (69 credits): from outside it is a hedged village at the foot of its hill
    (assets/town/meshy-mannish/Bree_Village.glb, `model` on patch:mume:15286448; docs/meshy-generation-list.md entry
    19); two gate leaves are made for its gates (WallKitRule.TIMBER_GATE_LEAF, IRON_GATE_LEAF), hung by the walls
    work. Off-screen pictures of the new props in twenty rooms (captures-2026-10-08/models/08-props-in-rooms/) show
    them standing at believable sizes (bench, bed, table with stools, trestle table, statue, haystack, cage, cart,
    well, round hut, roots, lectern, torch burning); *not judged from them:* facings (the cart's, the settle's), the
    sheaves beside the haystack (not made out), the hollow tree (out of frame), the lean-to, the notice board (a
    black frame); the haystack draws pale under the room's palette.
  - **First props, the laptop's batch 3, the Prancing Pony, 2026-10-08** (318 credits; docs/meshy-generation-list.md
    status, entries 2, 3, 18): thirteen props made and in their kinds (bench or settle, haystack with sheaves, wooden
    cage, trestle table, box bed, notice board, statue, roots, wall torch, round hut, lean-to); of the laptop's batch
    3 (origin/meshy-batch-3) in use: the ruined gate and the ruin's stair (entrance look `ruin`, now four), the
    roofed well, the cart, the table with stools, the stone pick where orcs built, and by new word rules a heap of
    bones (22 rooms), a hollow tree (13) and driftwood (10). *Not used, for the user:* the bar counter (5.3 x 2.6: a
    wall counter's footprint is 3.2; it wants a `bar` kind in inns), the stool (no kind stands a stool at its own
    height), the lion fountain (the built jet rises in the basin's middle, not from the mouth), the arch of mossy
    slabs (0.67 m clear: no figure passes), the gilded shield (whose halls?), the Forest Sentinel (a second huorn or
    ent body: its crown's weights are unchecked). The hollow-tree rule also fires in two rooms that are the inside
    of a tree. The Prancing Pony's model is made and waits for its `model` line (FIX.117).
  - **Timber walls and the stone walls of Men, 2026-10-08** (204 credits; docs/meshy-generation-list.md entries 8
    and 17): rooms with timber walls are drawn with the Meshy timber wall, braced wall and doorway
    (WallPieces.MODELS; the built boards stay as the fallback); worked stone in the region `bree` wears the kit
    `mannish` (WallKitRule.PLACE_KITS: wall, buttress wall, round gate arch, corner pier, plank door). Both rooms of
    a kit's door now hang the same named leaf (RoomDoors.leaf_name(); 5 of Moria's 132 two-way doors were named from
    one side only). *Left, the user's:* does Bree keep the stone, and which regions follow; the timber set reads
    darker and busier than the built boards (the braced wall is two fence panels on one another); nothing seen in
    play.
  - **Wall kit pieces, 2026-10-08** (180 credits; docs/meshy-generation-list.md entries 9 to 13; FEAT.3, FEAT.5,
    A.13): the dwarven kits hang their own leaf at its true size (the slab; the iron-bound oak leaf for a door called
    door, gate, iron, oak or wood), the elven kits a pair of leaves in the open archway (the doorway modelled shut is
    kept, undrawn); a kit may draw a piece with one of several files (`variants`, WallKitRule.variant()): a kept
    dwarven hall's walls with a half-column, a niche or a band (a fifth of them), a ruin's two broken walls, cracked
    doorway and broken pier; the elven house wall is plain, the windowed panel its variant. *Left:* nobody has seen
    them (Moria is too dark in the off-screen pictures); the band is a square meander; the choice by a room's words
    (a room that says columns takes the half-column) is not built; the defiled kit has no variants of its own; a
    grand portal (A8) and the pillars C2 to C9 are not made.
  - **Places seen from outside, 2026-10-08** (the user: the Grey Havens "drawn with the Men's walled-town model",
    "one for other elven places too", "fix blue mountains as well"; 120 credits; docs/meshy-generation-list.md
    entry 16): Ost-in-Edhil, Rivendell, Lorien, the haven of Valinor and the Dwarven Halls of the Blue Mountains are
    drawn by models of their own (their `model` in data/overlays/spaces.json; entrance_models_smoke,
    portal_icons_smoke). *Left:* the Grey Havens' model (`assets/town/meshy-elven/Grey_Havens_City.glb`) is
    installed and waits for its `model` on patch:mume:10231973 and on Forlond's outside (FEAT.4, the havens work);
    the user's look at all six; data/overlays/found.json's `layout_inputs` hash is stale after the spaces.json edit
    (found_fresh_smoke; the coordinator refreshes it at landing).
  - Look at all of it in the game (nothing was seen there): the kit props decimated in Blender to a quarter (gaps?),
    the rustic kit's sizes and the cart's facing, the fences' joins, the bright plants of the forest and garden kits
    under the rooms' palette, the stairs stretched to the built footprint (a gentle model's steps grow tall; the walk
    follows the built flight's line), the spiral's last steps, the creatures' rigs in motion, the hobbit-holes'
    textures beside the turf, the weapons' grips. A screen check list for the V section once the user can watch.
  - If a decimated kit item crumbles: Meshy's remesh per item (5 credits) instead of Blender's decimation (docs/meshy.md).
  - 192 of the 408 installed kit items have no kind yet (296 of 409 before the second pass of 2026-10-07, which put 78
    more into kinds as `any` models: docs/meshy-kits.md; the Secret Tree Bunker's diorama was dropped, the user,
    2026-10-07: its files, piece, catalogue and provenance are gone, the download stays under storage/meshy/; a third
    pass hung 25 at walls, below). What the rest would need, for the user to choose:
    - **A new kind with its word rule:** the six big rock spires and the flat-topped outcrop (a `crag` for "crag",
      "outcrop", "pinnacle"?), the three watchtowers and the palisade platform (a `watchtower` prop, or an entrance
      look), the skull totem and skull banner (orc camps), the wheelbarrow, the hand cart, the wicker basket, sacks and
      spilled coins (a hoard?), the gates in a fence, the winches and gear posts (a mine's or a gate's machinery).
    - **Hung at a wall: built 2026-10-07** (the user: a place to hang things; docs/meshy-kits.md "Hung at a wall"): a
      piece's `hang` height, at the wall slots, off the gap of a way through. In use: 8 hanging lanterns as the `lamp`
      under a roof or rock (139 rooms; the street lamp is as it was), 6 chains as `shackles` (26 rooms), 4 clumps of ivy
      as `vine` (380 rooms), 3 fire baskets beside the floor brazier as `torch:brazier` (4 rooms), and, only where orcs or
      trolls built, the demonic kit's 2 amber lanterns (1 room) and 2 hook chains (12 rooms). Nothing seen in the game.
      **Left, for the user:** the lantern under a green gem and the potion goblet (glowing), the arcane banner pair and
      the demonic banners (whose?), the chain bar and the hook bracket of the demonic kit (wide single pieces; the
      bracket's split is doubtful), the punching bag (modern, and it wants a frame). Questions: only 4 rooms' words say
      "brazier", so the fire baskets are nearly unseen: should some wall torches (304 rooms) be fire baskets too? Should
      the demonic wall torch (`dungeon_wall_torch_single`) be the torch where orcs built (36 rooms)? Words for chains
      were counted (124 rooms; most are "a chain of hills" and chain mail, and the `shackles` rules already read the
      ones that hang), so no chain rule was added. Hanging from a ceiling, in the middle of a room, is not built.
    - **Things that stand on a table or a shelf:** flasks, tomes, orbs, potion trays, candles, goblets (about 20):
      a "on the table" slot for kinds that have one, or left to the containers' contents.
    - **Ground cover, not props:** 11 grass tufts, 5 bright broad-leaf plants, the thistle, thorn bush and ferns, 4
      jungle plants; the undergrowth lists (NatureKit shrubs, ferns, tufts) are drawn in bulk, and models of 1,500
      triangles each there need a cost check on the Intel GPU first.
    - **Held back for their look, by the catalogues' notes:** the trees of "Evolution of a Tree" (15 models; flat bright
      green, cartoonish). **Tried in one wood, 2026-10-07** (the user: "Try in one wood, show me"): Chetwood by Bree, 62
      rooms, behind `data/props/tree_trial.json` (`on`, ships false; or `MUME3D_TREE_TRIAL=1` for one run); off-screen
      before and after pictures and a verdict per tree in /home/db/mume/storage/perf/kit-trees/pictures/index.md. Under
      the palette alone they come out near black, not bright; tuned (`saturation` 2.5, `lift` 0.08) the colour fits;
      the sculpted style beside the faceted trees and hedges does not. The user, on the pictures: "The trees look
      good to me"; so the trial grew to Mirkwood and Fangorn (60 rooms each, picks from the rooms' words; 352f9a79).
      Walked there on the Intel GPU it was "very slow. Sluggish" (about 7 frames a second, three to five times the
      primitives), so the 15 trees were made again at about 2,000 triangles with Meshy's remesh (75 credits; pieces
      grove_*_2k, `"set": "2k"` the trial's default; 2665f091). *Left:* nothing of the light set was drawn in Godot
      (no frame time, no picture); a light tree has about as many vertices as the first, so whether triangles were
      what the Intel GPU was short of is not known; the user's walk with the light set, then keep, tune or drop.
      The trial still ships off; its code and file go when that is decided. Also held back: the yellow and
      purple toadstools (fairy-tale), the demonic kit's banners, dais, crystals and skull archway (evil places only:
      needs a culture's appearance), the crystals of both kits (the built ones take their colour from the words;
      models would need one appearance per colour).
    - **Tried and taken back:** the three cauldrons over a fire (the built cauldron has a fire only where the words
      light one; the models always burn: they want a `fire` appearance of their own), the long and leaning drying
      racks (too deep for the clothesline's strip along a side).
    - **Fused or doubtful items:** the desk with a jar, the trough set, the coffin with its lid, the winch with a
      pillar, the brown lump with a skull; the four forest floor slabs (`forest_floor_tile_*`: installed, unused,
      still open).
    - **Single pieces:** the footbridge (the bridges are built spans: FIX.84), the rune chest (dwarven hoards:
      FEAT.5), the stepped wall, the fan of steps.
  - A way to choose a stair model by hand in the editor (the overlay's `way_models` is read but only a hand edit sets it),
    and the same for a kind's `any` piece.
  - Open questions: (the crate kind draws the Tripo crate and the rustic ones since 2026-10-07, f24e279a; the chest
    kind has the wide-model fault the crate had: FIX.86); (demonic weapons reach evil bearers by the bearer's side since
    2026-10-07, one name in two: the share and the dark staff for evil staves are to be looked at);
    whether the dark bull's-skull shield stays in the general shield row; who carries the crystal staff; (every
    entrance tower is the Meshy one since 2026-10-07); whether ruin words should be read
    from descriptions too (names only now: 2 ruins on the map); whether houses drawn in place get hobbit-hole models
    too (their walls would have to hide under the roof; since ae165641 a home NAMED a hobbit hole or smial outside the
    Shire is a small cosy model as an instance, but four roofed homes in Bree are still town houses: 117692, 117696,
    117697, 119462, each wanting a hand space) and a way to force the hill on a house that got a model;
    whether the Enchanted Forest's four floor slabs are wanted at all (they stay installed and unused).
  - **The second batch of downloads (2026-10-07, 52 models in `/home/db/mume/manual_downloads/`).** Every file is
    described, with its evidence, pictures and credits, in `/home/db/mume/storage/meshy/shortlist-2026-10-07/SHORTLIST.md`.
    Its "Import first" group is in (the user, 2026-10-07: "Import first group and try one tree-monster with rooted
    feet"; docs/meshy-kits.md, "The second batch"; docs/meshy.md, "A body on roots"). Open, each pointing at its table
    there:
    - **"Worth importing"** (20 models, about 110 credits): three more tree creatures (Forest Sentinel, the second
      Forest Guardian, the Lanternwood Guardian: 10 each, and they come back as the first did, so decide first whether a
      second and third ent body is wanted), the ruin stairs as an entrance, the rough mossy archway, a stone well,
      the lion-head fountain (its jet's place), a table with stools, the U-shaped bar (the `counter` kind is a
      stretched table), a wagon, the primitive pickaxe (orc and goblin mines: the `of` appearance the dwarven one
      uses), the gilded shield, a second chest, the carved rock stair, three driftwood logs, two stump scenes, the
      bones heap (a den's floor, not the small `bones`).
    - **"Only with a decision"** (12 models, about 50 credits): the woodland pavilion (no kind), the fairy-tale tower,
      the hollow split tree, the mossy dead tree, the redwood, the pole tripod, the nest, the barbarian dais (orcs
      only), the desert ruins, the hollow log called an arch, the vivid mossy log.
    - **"Skip"** (8): unless the user says otherwise.
    - **From the first group, for the user to look at or decide:** everything in the game (nothing was seen there);
      the mossy kit's two arched doors, two more arch frames and floor slab (pieces without a use: the ways between
      kit rooms may want them); the arch frame's fit (a 1.5 m opening over a 0.19 m threshold at the `archway`
      kind's height: wider needs a stretch that flattens its point, so a wider arch wants its own model) and whether
      the `worked` archway should be a frame too; the hearth's colour (charcoal: it may draw near black under a
      room's palette) and its fire's size; the lantern post beside the rustic one in towns of Men; whether the
      trees that are mobs (ancient oak, giant yew, birch tree: the `plant` pool) should be a third ent, as they are
      now by the pool's hash, or stay treants; a "dead"/"withered" appearance of the `tree` kind from the two dead
      trees (installed as pieces, the huorn's bodies now); the porcini as one mushroom of 0.5 m among clusters (a
      cluster of three wants a built group or a smaller size) and as a body for the fungus mobs (`Mushroom_*`);
      the Forest Lord trial (a notable of its own, marked a trial: keep, drop, or mend its head's weights).

## Handoff / resume

Triage 2026-10-29 (plan-2026-10-29/TRIAGE.md §1): superseded; September/October note series; live items owned by a 2026-10 record (FEAT.144/145, FEAT.117, FEAT.86, FEAT.151, FEAT.137, PERF.14, HUD v1)
