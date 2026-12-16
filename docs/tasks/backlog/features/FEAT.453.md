---
id: "FEAT.453"
kind: "feature"
status: "open"
priority: "P0"
area: "caves"
renamed_from: []
owner: "unassigned"
stage: "gate"
branch: "feat/453-granite-marble-basalt"
assignment: {"session": "a5f8f5c6-04fe-56ed-bc1d-20d6af8ef71f", "machine": "archalpha", "started": "2026-12-16T17:32:09Z"}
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

- One hollow draws two or more surfaces, each with its own grain, colour and relief, blended where the words change between rooms.
- Tunnels take different forms by their words (burrow, water-worn, collapsed, columnar, hewn), and carry plenty of dressing
  from their words (roots, webs, fungus, moss, ore, slime, formations, rubble).
- Earth tunnels (the Troll Warrens, the Road to Tharbad's burrows) read as earth with a burrow's shape, not grey rock.
- Every surface comes from a room's words (a rule over the reading, no hand list), and a room with no material words keeps today's rock.

## Validation

Bake tests for the surface weights (tests of bake/cave_shell); a rock shader smoke; tools/quick_gate.sh; off-screen pictures of a
mixed hollow (the Troll Warrens 6858/6860, an ABR ice-and-rock run, a Moria hewn hall) after the package's bake.

## Decisions and evidence

- 2026-12-01 the user: file it and start (quoted above). Recorded by the Cities Icons session, handed to Caves.
- 2026-12-01 the user, after the go: "Make sure to have different forms of the tunnels and a lot of \"decoration\"". So the shapes
  (burrow, water-worn, collapsed, columnar, beside natural, rough, finished) and the overlays and things in the hollow (roots, webs,
  fungus, moss, ore veins, slime, formations, rubble, the props the words name) are part of the goal, not an afterthought: each
  step brings its tunnel form and its dressing with its surface.
## Handoff / resume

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
