---
id: "FEAT.453"
kind: "feature"
status: "done"
priority: "P0"
area: "caves"
renamed_from: []
owner: "unassigned"
verification: {"visual": "Check rock and earth transitions, named cave dressing, clear paths and preserved hand placements"}
topic_plan: "self"
fast_check: "Run tests/test_cave_shell.py for formation choice, clearance and excluded cave forms"
deep_check: "Check the baked mixed hollow and named ceiling and floor formations from the walking line"
implementers: ["01a292b2-0eca-72e1-9cbb-d44fd12c82a0", "Caves"]
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# FEAT.453 — Cave and tunnel surfaces from the game's words: mixed surfaces in one hollow, earth and burrows, granite, marble, basalt and the rest
## Goal and scope

The user, 2026-12-01, on extending the rock relief (parallax POC ffe54425b, rock colour per room 718fa6a04) to more surfaces and the
tunnels' shapes: "Can we extend rock relief to support other types or kinds of surface material? Including also the way the shape of
the tunnels behaves? Hewn, dirt earth tunnel etc?"; then "I'd like to add as many as we have mentioned in the game for tunnels"; then,
on the proposal below: "File and start work on this topic. This brings the biggest visual improvement right now". Track: Caves.

Census and proposal (every TUNNEL and CAVERN room, 3,933; keyword counts are upper bounds, a reading pass per room confirms before a
rule): indemma-knowledge proposals/tunnel-surfaces-2026-12-01/ (PROPOSAL.md, census.py, census.json). Today one hollow is one mesh
with one stone (bake/cave_shell/tone.py stone_of(): "", ice, hewn; RockMass.STONE_MAPS), its tone per point (soot, damp, rust, pale)
and three finishes (natural, rough, finished; bake/cave_shell/rooms.py).

Order (the proposal's, the user's go):
1. The engine change: mixed surfaces in one hollow: a per-point surface weight (as the tone already is) in cave_shell.bin, a
   texture array in the rock shader, the relief (parallax) reading each surface's own height map.
2. Packed earth / soil / dirt (about 389 rooms) and clay and mud (151, a wet earth variant), with the burrow shape (round, lumpy,
   sagging roof, slumped foot).
3. Granite (99), marble (60), basalt (42; columnar shape).
4. The rest: limestone / chalk / sandstone (one layered set, tinted), slate / shale, obsidian, crystal / quartz (an overlay).
5. Overlays by the words: wet sheen, roots, webs, fungus, moss, ore veins, slime; new shapes water-worn and collapsed.
6. Stains and dirt (the user, 2026-12-01: "Do you plan to add moss, fungus etc, may be some stain and dirt on the floors?"):
   - the overlay slots CSH6 already carries but nothing fills or draws yet: organic (fungus, mould, slime, guano, refuse, lair
     filth by the words) and mineral (crystal, salt, ore, flowstone crusts and streaks);
   - every floor, with or without words: grime and dirt gathered in hollows and along the wall feet, a lighter trodden path
     between the exits, seep stains under wet walls; lairs (troll holds) darker and filthier;
   - moss and fungus sit where it is damp, low and dark (cracks, hollows, wall feet), never spread evenly like paint;
   - mushrooms as models belong to B2, the dressing.

7. Wood and web tunnels (the user, 2026-12-01: "room 107037 and rooms around it are made as caves. They claim to be tunnels, but
   the point is - they are WOOD TRUNK tunnels."): a hollow whose words make it of trunk, bough and bark (inside a tree, round a trunk,
   through the canopy) or woven of web and branches is no rock: surfaces "wood" (bark and bare dark wood) and "web" (grey silk), a round
   tube's form with branches through it, no dripstone. About 110 shell rooms by a first count (Inside a Dark Trunk 33, Dol Guldur 13, the
   Old Forest Road, Emyn's webbed ways, hollow trees); a web over rock stays rock with a web overlay.
   Built (feat/cave-wood-453): tone.trees_of_frame() reads each room (inside a trunk: wood walls and floor; web among boughs: web walls
   on a bark floor; rock, cave, grotto, earth, dug or underground named keeps the land's rock, a likeness does not) and, where half a
   frame's hollows are a tree's, gives the rest that name web or boughs their kind ("107037 and rooms around it"). 57 shell rooms: Inside
   a Dark Trunk 33 web and 3 wood, the Old Forest Road's webs 8, Wild 3, Entangled Trees 2, Dark Narrow Tunnel 1, seven hollow trees.
   Dol Guldur's webbed pits, Emyn's webbed tunnels and the spider grottos name no bough or name the rock: rock, their webs B2's dressing.
   Form "tree" (field.FINISHES): round in plan, smooth, a high round vault, no dripstone. Surfaces wood (Wood062), bark (Bark001) and web
   (drawn by tools/pack_cave_stone.py) in the cave_stones arrays (8 slices), in their pictures' own colour (shader STONE_OWN).
   CaveShellDraw warns when the arrays are missing or hold fewer slices than the file names (the laptop's flat caves, FIX.777).
   Left for B2: branches through the tube and the webs over rock, as dressing.

7b. Tree-nest rooms: silk tubes, not caves (AGREED by the user, 2026-12-02: "Agreed"; not now). Design, verbatim: "no rock, a thin silk
   skin with a torn edge, a floor of boughs with gaps, and a web veil on top that opens over your figure. The 3 trunk rooms keep a solid
   mass: bark outside, dark heartwood on top. It becomes a step of the cave surfaces work (FEAT.453), not for now, and the six deciders go
   into the one-owner registry." Source: <storage>/fable-1202-trunk-ways/REPORT.md A3-A5. Price: about 1 working day of one Opus worker
   (about 1 M tokens), 1 trial bake plus one picture round. State: not now. Registry row: room.hollow (docs/contracts/facts.json), its six
   deciders listed as known copies, removed_by "FEAT.453 step 7b".

Textures: CC0 sets like Ice001 and Rock050 (ambientCG); no Meshy spend. Sand and gravel are floors; masonry and brick are the kits.

## Acceptance

- In a natural cave with space, named stalactites hang, stalagmites rise and flowstone grows on the wall or floor. Keep the walking line and floor models clear. A likeness alone asks for no formation.

- One hollow draws two or more surfaces, each with its own grain, colour and relief, blended where the words change between rooms.
- Tunnels take different forms by their words (burrow, water-worn, collapsed, columnar, hewn), and carry plenty of dressing
  from their words (roots, webs, fungus, moss, ore, slime, formations, rubble).
- Earth tunnels (the Troll Warrens, the Road to Tharbad's burrows) read as earth with a burrow's shape, not grey rock.
- Every surface comes from a room's words (a rule over the reading, no hand list), and a room with no material words keeps today's rock.

## Validation

Capture rooms: 113374 116777 17266 552 1522 3311 6858 6860

Bake tests for the surface weights (tests of bake/cave_shell); a rock shader smoke; tools/quick_gate.sh; off-screen pictures of a
mixed hollow (the Troll Warrens 6858/6860, an ABR ice-and-rock run, a Moria hewn hall) after the package's bake.

## Decisions and evidence

- 2026-12-01 the user: file it and start (quoted above). Recorded by the Cities Icons session, handed to Caves.
- 2026-12-01 the user, after the go: "Make sure to have different forms of the tunnels and a lot of \"decoration\"". So the shapes
  (burrow, water-worn, collapsed, columnar, beside natural, rough, finished) and the overlays and things in the hollow (roots, webs,
  fungus, moss, ore veins, slime, formations, rubble, the props the words name) are part of the goal, not an afterthought: each
  step brings its tunnel form and its dressing with its surface.
## Handoff / resume

2026-12-20 B2 second part, feat/cave-props-1220 at d6c76301a4. The reading selects an existing mushroom look in caves and tunnels. The first and second parts are independent. Props tests passed (148), landing gate passed. Check the glowing fungi in 1569 and 8328 and the huge fungi in 115417 after bake. Ceiling roots still need measured hanging positions. Do not duplicate the exact ceiling lines in the Troll Warrens. Moss, slime and mineral stains already use the shell overlays.

2026-12-20 B2 first part, feat/cave-dressing-1220 at bccaead8fe. The pre-change cave_shell.bin lacks the named stalactites in Small Cavern 113374, flowstone in Sloping Tube 116777 and stalagmites in Bed Cavern 17266. Check these after the package bake, including the floor model footprints and clear paths. Tests in test_cave_shell and test_cave_shell_ways passed (124). Named growth now gets first choice of space in natural dry caves. The other B2 props, mixed hollow pictures and deferred step 7b remain open.

Updated: 2026-12-20 03:35 CET (agy-ea3b, clean handover)
Commit: step 5 landed on `origin/main` in `d00fcdb9de` (`bake1219night-r3`, branch `feat/453-step5-followups-1219` @ `295fba248f`; step 4 in `e217ba0a04` / `bake1218b`)
Implemented: A, B1, step 3 (granite, marble, basalt), step 4 (remaining rocks, water-worn/collapsed forms, crystal), and step 5 (+18 missed rock rooms, -5 false collapses, glass-like crystal / crystal ice fixes, `CUSTOM_PARTS` derived from `TileStore.MOST_LAYERS >> 2`).
Validation: `quick_gate.sh --landing` PASSED (4/4 Godot smokes + 404 Python modules) + `bake1219night-r3` release bake & landing gate PASSED.
Next action: B2 cave dressing (`dress_room()`: roots, webs, fungus, moss, ore, slime, formations, rubble by the words) and post-bake visual verification pictures of step 4/5 rock rooms.
Blockers / unverified: no picture of the step 4/5 rock rooms yet after `bake1219night-r3`.

Earlier state (2026-12-01):
Updated: 2026-12-01 CET
Commit: feat/cave-surfaces-453 (A and B1; plan: storage caves/feat453-plan.md)
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented:
- A (step 1, the engine): each room's walls and floor take their own surface, per point in the shell's tiles (CSH6: the two layers that
  weigh most, the first's share, four overlay amounts; bake/cave_shell/tone.py layers_at()); the game reads them into CUSTOM0/CUSTOM1 and
  cave_shell_top.gdshader draws the two heaviest of twelve layers from texture arrays (CaveShellDraw.stone_arrays(), from RockMass.STONE_MAPS),
  met by their heights; wet and moss from the words over any surface. One material per rock colour (the frame's stone left the look key).
- B1 (step 2, surfaces and shape): earth and mud from the rooms' words (tone.ground_of_text(): 345 cave rooms, 180 earth walls, 88 mud,
  76 a floor alone), ambientCG Ground103 and Ground051 (keep/downloads/cc0-cave-earth-2026-12-01); the burrow form (Room.form, field.FINISHES
  "burrow": rounded, lumpy, a low sagging roof; no dripstone in earth); troll holds sized for trolls (the user, 2026-12-01: "Note, that
  warrens has to host huge almost 3m big trolls. It seems quite small at the moment."): rooms.FOLK_SIZE by the area's or the room's name,
  big rooms as halls (big_of()).
Validation: tests/test_cave_shell.py (surfaces, overlays, tint, packing, earth rule by the rooms' sentences, troll size, burrow, halls);
tests/cave_shell_file_smoke.gd; shader_compile_smoke headless and Forward+. Dry run of the Warrens frame (storage/caves/dry453b): hollow
area median 1.23x main's, 6858 0.94x (it fills its cell round its way; ceiling 4.3 -> 7.4 m), 0 file faults.
- Step 6 (branch feat/cave-stains-453, on the A+B1 package): organic and mineral overlays by any sentence of a room's words, dirt on every
  floor (tone.dirt_of(), stain_shape(): patches, toward the walls, worn off on the walking lines), CSH7 (a fifth overlay byte; CSH6 and
  CSH5 still read); the shader's dirt, slime, fungus clumps and mineral streaks and crusts.
Next action: hand step 6 over once the A+B1 package has landed; then B2, the dressing (dress_room(): roots, fungus, shoring, rubble, webs by the words; hand items exact and never displaced,
FEAT.p-exact-hand-items); then step 3 (granite, marble, basalt, columnar).
Follow-up for the user (a MAPEDIT question, not now; the Coordinator, 2026-12-01): 6858 Lair of the Earth Trolls fills its whole 16 m cell
round its way already; more floor for the trolls' hall needs a map edit (a bigger cell or a joined room).
Blockers / unverified: no picture yet (after the package's bake: 6858/6860 with Trix in frame, an ABR ice run, a Moria hewn hall).

## Step 3, 2026-12-16 (feat/453-granite-marble-basalt)

Implemented: granite, marble and basalt as cave surfaces from the rooms' words (tone.rock_of_text(): the room's name, or the first such
word in a sentence naming what holds the room; an altar, pillars, rubble, a throne or a likeness is no rock of the hollow); over the map's
cave rooms 75 granite, 41 basalt (31 Dol Guldur), 35 marble (22 Moria). Order of a surface: tree, ice, earth or mud, then the rock,
then hewn. Pictures (keep/downloads/cc0-cave-rock-2026-12-16): granite is Granite005A's speckled colour over Rock028's relief (ambientCG's
granites are flat polished countertops), marble Marble012, basalt Rock035, in their own colour (STONE_OWN); the mountain pack now
holds 11 slices. Basalt left natural or dug rough is the new `columnar` form: little wander, a tall roof, its wall in flat-faced
hexagonal columns (field.column_ribs()). tools/pack_cave_stone.py reads tone.LAYERS (its own copy deleted) and replaces its outputs
instead of writing through the store's hard links.
Validation: tests/test_cave_shell.py (word rule by rooms' own sentences, surface order, columnar form, flat column faces); a Python run
of the Dol Guldur frames (266 rooms, 757 k triangles, 0 holes, 0 folded edges): 33 basalt rooms, 29 columnar; Moria 21 granite, 2 marble.
Unverified: pictures after the package's bake (a Dol Guldur basalt lair 116208, a Moria granite hallway 34286-34288, a marble tunnel 34294).
Next: step 4 (limestone, chalk and sandstone; slate and shale; obsidian; crystal as an overlay). Built floors and walls: FEAT.649.
Review (fresh Claude reviewer, Codex out of quota; <storage>/reviews/claude/feat-453-granite-marble-basalt.md): LAND, two SHOULDs fixed
on top. (1) The columns were finer than the 0.5 mesh grid (1.1 apart): now COLUMN_SIZE 1.5 (faces about 1.7 across), rib 0.7, and the
test measures the columns' share of the wall where the mesh samples it (field.STEP), 0.05-0.07 before, 0.14-0.16 now. (2) The rock
word needs to be joined to what holds the room (ROCK_NEAR, ROCK_MADE with the hollow named), not a holder anywhere in the sentence;
the first rock named wins and another rock first or in the name gives none: 113372 Small Tomb, 9454 Limestone Tunnel and 118706's
"texture of granite" are no rock now, 9417, 115807, 109496 and the Moria gathering halls are. Closed-shell cases with columnar basalt
added. Left as noted: basalt called smooth (a lava tube, 115691) still gets columns; columnar rooms carry no formations (rubble too).

## Step 4, 2026-12-17 (feat/453-step4-rocks-1217)

The user, 2026-12-17: "Partly done, work left: * FEAT.453: more rock types, cave forms, dressing. ... COntinue work on thise". This step:
the rest of the rocks and the water-worn and collapsed forms; the dressing (B2, dress_room()) stays for the next step.

Implemented:
- Rocks: tone.ROCKS maps the rock words to surfaces: granite, marble, basalt as before; limestone, chalk, sandstone; slate and shale (both
  drawn as slate); obsidian. tone.rock_of_text() reads them all by step 3's rule (the name, else a rock word joined to what holds the room);
  chalk writing ("written in white chalk"), a colour ("slate-grey", "slate-blue"), a likeness, a thing of the rock (formations, pillars,
  scraps, shards, "obsidian-lined niches") give none. LAYERS (and CaveShellDraw.CAVE_STONE_LAYERS) hold 16 surfaces now: the shader's
  four weight vectors are full, so another surface needs another scheme (two layer indices a point already; the weights carry the blend).
- Pictures: no new download. tools/pack_cave_stone.py FROM_GROUND takes the store's ground pack's layered rock (Rock051) for limestone
  (pale grey-buff), chalk (near white, softer), sandstone (warm tan) and slate (blue-grey, its beds twice as fine), and its dark rock
  (Rock035) for obsidian (near black), each picture's light, dark and relief kept over the rock's colour; all in their own colour
  (STONE_OWN); obsidian drawn glossy (the shader's STONE_SMOOTH). Mountain pack pushed (store e5703d3f, 16 slices). Need a real picture:
  obsidian (glassy, conchoidal), chalk (soft white without Rock051's beds), slate (split along its cleavage); recorded in
  assets/mountain/README.md.
- Crystal as an overlay: tone.crystal_of_text(): crystal, quartz, amethyst or geodes in what holds the room, or the room's name; never a
  thing of crystal (lamps, a boulder, shards, a fountain), ice crystals or a likeness. Crystal and quartz left the mineral overlay's words
  (one owner). A sixth overlay byte: the shell's points carry 9 layer bytes (packing.LAYER_BYTES = 3 + len(tone.OVERLAYS); bake/tiles/pack.py
  TileStore and the native decoder native/band_body/src/tile_arrays.cpp: MOST_LAYERS 12, CUSTOM2 in the game; tests/tile_sample.py packs 9
  bytes so tile_store_smoke holds script and native to the same arrays); the shader lays pale facets with their own tilt, glossy, in patches and hollows.
- Forms: tone.wear_of_text() and Room.wear: "collapsed" where the name says so (collapsed, cave-in, crumbling, rubble, rockfall) or the
  words have what holds the room fall in; "water-worn" where the name says so (eroded, underground stream or river) or the words have
  water shape it ("worn smooth by eons of water erosion", "formed by an underground river"); worn by feet, a fall held off ("preventing
  it from collapsing", "a cave-in does not seem likely"), a thing formed by water (stalactites) or a lava flow are neither. Room.form:
  tree, burrow, then collapsed (natural or rough), water-worn (natural), columnar, else the finish. field.FINISHES "water-worn": a
  wandering smooth tube (fine 0.15), round corners, a low smooth vault, its walls cut back in grooves at the water's lines
  (Finish.notch, mesh.water_lines()); "collapsed": jagged, uneven, its roof broken up into fallen-out slabs (Finish.slab, mesh.slabs():
  flat blocks with edges between, never lower than the plain roof, whole at the walls) and its floor strewn with what fell (formations:
  Kind.fallen, rubble and broken stalagmites, no growing dripstone). Both take round ways (ROUND_FORMS).
- Registry: fact row shell.surface (owner tone.surface_of; drawn_check the packed tile's layer bytes).

Census over the shell's 3,877 rooms (owners(), the map's words; scratch script, numbers only): rock words limestone 47, sandstone 10,
shale 11, slate 3, chalk 2, obsidian 8 (granite 90, basalt 35, marble 10); surfaces drawn limestone 46, sandstone 10, slate 14, chalk 2,
obsidian 8 (earth, mud, ice or a tree win over the rest). Wear: collapsed 116 natural, 53 rough, 19 finished (kept finished); water-worn
101 natural, 9 rough and 1 finished (kept their finish). Forms after the order: collapsed 158, water-worn 97, columnar 30, burrow 272.
Crystal overlay 35 rooms (Crystalline Cavern 17277, Crystal Cave 118609, Azure Cave 37221, the Vault of Athoin 5130 ...).

Validation: tests/test_cave_shell.py: the rocks by the rooms' own sentences (by id) and their layers point by point; crystal by its
words and its byte; wear by the rooms' sentences and the form's order; a collapsed roof's slabs (never lower, whole at the walls, edged)
and its fallen pieces; the water lines; the packed tile's ninth byte; tests/tile_store_smoke.gd the CUSTOM2 channel, script and native alike; shader_compile_smoke.
tools/quick_gate.sh --landing on the tip.
NEEDS BAKE: the cave shell stage (cave_shell.bin: new surfaces, forms, the ninth layer byte; an old file still reads, without crystal)
and the store pull of the mountain pack before it (the game warns and draws flat caves when its arrays hold fewer slices than the file
names). Pictures after the package's bake: a limestone cavern (Road to Tharbad 121909 Huge Limestone Cavern, 116772 Central Dome), the
Shale Caverns 119963-119972, obsidian 13414/115687, a crystal cave 37560 or 118609, a collapsed cavern 18558 or 60216, a water-worn
tunnel 18785 or 116041.
Remains: B2, the dressing (dress_room(): roots, webs, fungus, moss, ore, slime, formations, rubble as props by the words); step 7b (tree
nests, not now); real pictures for obsidian, chalk and slate.

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: landed 2026-12-02; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply
- the branch field was: feat/cave-wood-453
- staged by the old landing rule (an id in a commit message): a first candidate for the fingerprint check against the bake of its filing day (FIX.791 step 4)

## Requests of 2026-12-01 held here (verbatim; filed 2026-12-02)

The user's own requests from their install, analysed in the root-cause run and taken off the requests Worker once held by this
ticket (the user, 2026-12-02: "If the tickets have either mapedit OR fix ticket filed, then they may be removed"). The picture of
each is kept at <keep>/finds/request-pictures/<request id>.webp.

- REQ-26, request 36838477a2b1881adddc02c79cf4bbca, 2026-12-01 21:16, room Tunnel around a Huge, Gnarled Trunk (107037): "No, no, no - all this tunnels are huge gnarled TRUNKS. Not rock. This whole place is above ground in the air in tops of the trees. If you do a tunnel, then do it rood trunk like."; picture <keep>/finds/request-pictures/36838477a2b1881adddc02c79cf4bbca.webp.

## 2026-12-20 Ceiling roots

feat/cave-roots-1220 de3a9d6751 pushed, coordinator 63874f367909. Verified roof readings hang the existing root mesh at the local ceiling. Exact hand lines win. 149 Python checks, 6512 fixture checks, final gate 5 Godot and 32 Python modules. Verify 117382, 117773 and hand roots in 6883 after props bake. Earlier formation and fungus checks still due.

## Cave additions landed

3695962465 includes bccaead8fe formations, d6c76301a4 mushrooms and de3a9d6751 hanging roots. Package verification and post-bake gate passed. Broader topic remains open.

## 2026-12-21 win2200 follow-up

Formations, mushrooms and roots landed with win2200 on main 3695962465. Awaiting cave dressing verification against the room words and clear paths.

## Rescued 2026-12-22 (Orga)

Rescued from branch records/unfinished-tickets-1218 @ fea275eb60 (2026-12-18, hand-over of the closed topic "Finish the unfinished topics"). Its next action was step 5 (the rocks step 4 missed) and then the roof cap from the review. Checked against main 9bb3d5e71c: both are done. Step 5 landed in d00fcdb9de; the roof stays under a built room since e217ba0a04 (headroom() in bake/cave_shell/mesh.py). Still true: nobody has looked at pictures of the step 4 and 5 rock rooms. The hand-over names 119886, 9260, 115690, 115686, 109703 and the slate rooms; they belong in the picture list beside the step 4 rooms. Not checked: the smaller findings 7-10 of <storage>/reviews/claude/feat-453-step4-rocks.md, for example the water lines cut in the wall (8) and obsidian drawn as a rough rock (10).

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
