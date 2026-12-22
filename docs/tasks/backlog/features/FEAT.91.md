---
id: "FEAT.91"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
legacy_id: "FEAT.91"
owner: "unassigned"
closed: "2026-12-12"
---

# FEAT.91 — Natural separators: clear, natural, varied barriers on closed sides
## Goal and scope

Proposed (from the user's asks, 2026-10-23: "more clarity (it must be clear, there is NO WAY in this direction), more natural feeling and more variety"). Study: docs/tasks/natural-separators/STUDY.md (cases, counts, words, approaches, illustrations in img/), rocks: docs/tasks/natural-separators/ROCKS.md. Needs the user's pick of the order before any build; one track at a time, Sonnet by default.

Steps in order:
1. Rules: clarity aids (barrier at least 2.4 high, no gap wider than 0.8 except at exits, exit gap 2.6-3.2 with taller flanks) as one contract test of a rule, not of map state.
2. Hedge and fence sides (about 5,500 + fences): one continuous strip along a wandering line, 2.4 high (hedge) or 1.3 + capstones (wall); fewer low fences.
3. Forest and thorn sides: layered thicket (low brush, shrubs, trees, dark core, 6-8 deep) plus deadwood; words impassable/dense/tangle (about 700 rooms) get the darkest core.
4. Water and marsh sides: channel + reeds + ford (bake depth), water no longer "rock"; read marsh/reed/bog words.
5. Secret exits: barrier whole from outside, gap hidden behind a bush or overgrown arch, shown on discovery (growth_doorway.gd has no secret case today).
6. Land: forest and field banks 1.5-2 m in the bake (one gated release); rocks per ROCKS.md.
7. Variety by seeded choice per side (terrain + words + region), 3 looks per terrain.

## Acceptance

- On every closed outdoor side the barrier is at least eye height and has no readable gap except exits; secret exits look closed until found.
- No row of single pieces on the cell line; at least 3 looks per terrain.

## Validation

Not started (study only). NO SLOT.

## Decisions and evidence

- **The user, 2026-10-23, on the study's captures and photos** (two photos of red-orange sandstone river cliffs: near
  vertical faces with horizontal layers, undercuts and small caves, roots hanging over the lip, pines on top, grass and
  bushes at the foot):
  - The secret exit's branch screen (capture sep-cap-secret): "looks great. May be just a bit less square."
  - Trees and bushes as a barrier "should twist a bit, not stand like | | | | | but build more of XXX, this is
    instantly a much harder passage for a human brain." So a barrier of growth leans and crosses: trunks tilted
    10-35 degrees both ways, crossing pairs, fallen trunks lying diagonally, branches interlocking; never upright
    pieces at even spacing.
  - Hills as a barrier "has to be less sloppy. It has to be more of a cliff." So the earth bank (BANKS.md) is a STEEP
    earth/soft-rock cliff (sandstone-like: orange to ochre, horizontal strata, undercuts, small hollows, a grass and
    root lip, trees on top, grass and bushes at the foot), not a gentle 35-60 degree slope. BANKS.md option (c),
    gentler shapes, is dropped; keep the steep shapes and change the material by the words (grey rock for hard words
    and mountain country, the sandstone-earth cliff elsewhere).
  - Chasms in the geometry "whenever possible, like this canyon near warrens - it was possible to add a cliffy chasm
    there, but it wasnt done." Rocks between rooms bigger and bulky, reaching into the exterior behind where there is
    space. Hills improved, mountains varied in colour and form.
  - The canyon (2026-10-23): "The Canyon Trail in the Trollshaws (rooms 6572-6577) including the rooms below, which are
    the Canyon floor then." Package 5's target.
  - "we have fences sort of on "both" sides of the rooms" (sep-cap-hedge): the double build of a shared side, each copy
    set into its own room; package 11 (one barrier per edge) removes it.
  - "Water edges and hills on your screenshots are exactly my complaint - they look very much approachable and
    walkable." Packages 7 and 12.
  - "also add deathtraps. they usually are also falls" (2026-10-23): package 20, one fall rule with the fall rooms.
  - Performance: "we might have to think about reworking the shaders, but we do need mechanics how to do barriers and
    land." Mechanics first; performance a cost per package (PERF-CONTEXT.md), not a veto.

Study in docs/tasks/natural-separators/. Related: FEAT.55 height field, FEAT.67 land borders.

Step: Banks vs cliffs (2026-10-23): tall grey walls stand where descriptions say bank/slope; mechanisms, counts and options (earth-bank look, rule, shape, dressing) in docs/tasks/natural-separators/BANKS.md; recommended order a+b, then d, then c.

Work packages (2026-10-23): docs/tasks/natural-separators/WORK-PACKAGES.md (15 packages in order, two bake batches),
from ADVICE-GEOMETRY.md and ADVICE-DRAWING.md on FACTS.md. Scheduled after the plains facelift.

Track A first round (2026-10-23): branch feat91/growth-barriers 2f2c19e74 (pushed, NOT for landing). GrowthBarrier.plan
(src/runtime/rooms/growth_barrier.gd) lays a side out as data (overlap, 2.4 core, wandering line, lean 10-35 degrees, three
arrangements, words, exit gaps); RoomBorders.build_growth_run builds it on the baked-land path only. Gate 12 of 12. Not
done: the old-bands path (a C++ twin, native/band_body, must change with it: a decision), merged mesh/MultiMesh (each
piece still a node), the secret screen's line. Look: field hedges read as a tall wall of big round blobs; the lean is not
visible; forest sides barely change; a marsh side got a hedge (wrong kind). room.sides +14% on a Fornost-road walk (513
-> 585 ms). Resume after packages 1-3 (WORK-PACKAGES.md): build on the batching, better bush/stem models, then the look.

Package 1, Measure (2026-10-24, branch feat91/1-measure): labels room.side.border / .land / .band / .hedge and
kit.load.barrier / kit.mesh.barrier in the long-frame log; a `borders_off` row and census class `borders` in
frame_cost_probe; a `BARRIERS` line (sides and pieces built and shown, owner flips) in long_frames_probe. Baseline on the
desktop in docs/tasks/natural-separators/BASELINE.md (Bree + Fornost walk, Mobile and Forward+): barrier labels 14-24 % of
the old room.sides; a third to a half of the barrier sides and pieces are the hidden second copy (package 11's prize);
about a third of update_owners() runs flip a side (3-7 flips a step). Room fingerprint against main: 0 of 3075 differ.
The laptop walk is the user's later.

Owner sides (2026-10-24, branch feat91/owner-sides, stopped at the measurement): the plan was to skip a shared side at
build time where the neighbour across is already built and wins `shows_over()` (no deck, no turf model), and build it late
when the room must show it. Measured first with a counter only (the rule simulated in `make_room()`, neighbours = the
window's views and the resting pool; patch in storage/tmp/owner-sides/skip-measure.patch), headless Bree + Fornost walk,
two runs (second in brackets):
- over the walk 4595 [4680] side units built (whole sides and long-side pieces), 26209 [26596] drawn nodes under them;
  the rule would skip 934 [944] units (20 %) and 4762 [4831] nodes (18 %), 143 [150] of them barrier sides;
- late builds the window would then need: 84 [93] units, 282 [305] nodes, 0.37 [0.41] a step;
- net about 17 % of the side nodes and so roughly 17 % of room.sides (1668 [1345] ms), not the third to a half asked;
- in the settled window (end of Bree / Fornost) 44 % / 42 % of side units and 39 % / 32 % of their nodes are hidden
  copies, but only 43 % / 30 % of those would have been skipped: in about half the pairs the room that wins is built
  after the one that loses (the reach builds outward from the body; ids, scale and buildings do not follow it).
Risk found in the cache and build check: a side's build is not separable after the room is built (build_map_room() drops
sides_known, soil and its catalogue; after the sides come RoomMaterials.dress, raise_walls, corner masses, soil skirt,
town fronts, wall-art props that read the side's wall pieces, unstretch_by, RoomPlans band bodies per room);
frame_digest() and room_fingerprint count nodes, so with order-dependent skipping a frame shown from the cache (contract 4)
and a room built in steps (contract 7) would no longer equal a fresh build without changing both; resting rooms and
cached frames come back with whatever they skipped, so the skip has to live on the view. Gain small for that risk: not
built. The larger prize (the hidden ~40 %) needs one owner per edge independent of build order: package 11 proper (an
edge layer), or dropping the loser's copy once the winner stands (saves nodes, not build time).

Package 2, Batch the side pieces (2026-10-24, branch feat91/2-batch, pushed, not landed): the land path's border pieces
(`RoomBorders.build_natural_run` / `build_built_run` / `_border_extra`: rocks, lip, cairns, hedge, trees, reeds, wall, fence,
logs and cairn piles) are laid exactly as before on a scratch node through Placement, handed to `BarrierBatch`
(src/runtime/rooms/barrier_batch.gd) as data (mesh, transform, colour, lift) and drawn as one MultiMesh a mesh a side. The shade and
tone that were a material each are the instance colour (palette.gdshaderinc multiplies `COLOR` into the tint), the material
is the piece's at the white shade; MODEL_MATRIX is the instance's, so the grain is too. Metas `border*` and `opaque_material`
move to the batch, with `placements`, `colours`, `lifts`, `box` beside it. Rock accents (rocks, lip, cairns, cairn piles) are
marked SightLand; SightLand asks a batch piece by piece (`parts_of()`, `box_of()`). Goal set first: package 1's baseline,
barrier nodes 384 / 2655 in view and 58-75 barrier draws at Bree 117089 / Fornost road 116867. Desktop, off screen, raw in
storage/tmp/feat91-2/:
- nodes: the fingerprint sample's land-path border nodes 5060 -> 1616 batches (3.1x); the walk's windows, barrier-side nodes
  Bree 3871 -> 1057, Fornost 2243 -> 477 (14.1 -> 3.9 and 13.3 -> 2.8 a side);
- one view (frame_cost_probe, borders_off), Fornost road 116867: barrier nodes 2654 -> 643 (instances 2655 both); draws
  Mobile 930 -> 901 (the barriers' share 60 -> 27), Forward+ 831 -> 805 (76 -> 47), shadow draws 277 -> 246 / 326 -> 298;
  Bree 117089 unchanged (384 nodes): its barrier sides are hedge runs and the old run, not batched here; GPU ms in the noise;
- build time: headless A-B-A-B walks under one load, room.side.land 262 / 262 ms base against 271 / 279 batched (+3-6 %),
  room.build +1 %: no build gain, the win is nodes and draws. The renderer walks (Mobile, Forward+) ran under load 10 (base)
  and 3 (batched), so their ms are not an A/B; their node counts are the lines above.
Contracts: `room_fingerprint --flat` (new: border pieces one line each, node or batch instance) against main: 0 of 3093 rooms
differ, every piece in the same place, mesh, effective tint, lift, shadow and layers, and the rest of each room unchanged; the
plain fingerprint differs in 269 rooms, exactly the rooms with land-path borders (the pieces' nodes became batches). The
frame digest (contract 4, instance_cache_smoke) and the build in steps (contract 7, reach_preload_smoke) pass: the batch is made
in the order its first piece came. Captures (Bree, Fornost road, 2 views each, Forward+ and Mobile, against a second run of
main for the noise): 6 of 8 within noise; fornost-b beyond it in both renderers (0.13 % of pixels): leaves of distant hedges, the
mesh LOD now picked per batch instead of per piece (LOD-carrying border nodes 95 -> 22), the hedges read the same.
Not batched (next, same API): RoomHedges.build_hedge_run (hedge sides of rooms the land does not hold), the old natural run and
dress_foot in build_natural_boundary, RoomMarks.lay_steep_mark, the bands. Package 4 builds the growth barrier on BarrierBatch:
add() its stems, scrub and deadwood (leans are in the transform), one MultiMesh a mesh; generated meshes can be added as their
own mesh once cached by seed.

Packages 5 + 20, census (2026-10-24, branch feat91/5-chasms, map adra-2026-09-20): the map has 70 deathtraps; by their words
(SpaceRulesMap.death_kind(), fire, then water, then fall) 32 falls, 5 water (waterfalls, a maelstrom, mud, a geyser), 2 fire (the
Red Eye, scalding steam), 31 other (about 30 with no words at all, 1 collapsed corridor). No fall room lacks the DEATHTRAP flag: the
11 unflagged rooms with no way out that a way leads into have no fall words, and the Canyon's 6584, 6587, 119702, 119703 ARE flagged
on this map (MAPEDIT.76's audit line was wrong); they had no lip because trap_features()' own word gate (DROP_WORDS) missed "far
below". On the world's land: 28 deathtraps, 20 falls in 13 chasms (cells touching at a side or corner), 8 not falls (the waterfall
7136, 7 without words). Main's bake cut a lip at 3 of them (Redhorn 15252, 15272, 15273), none at the Canyon. Rooms step into 6
chasms (the Canyon from 6572, 6573, 6575, 6576; 8677, 15251, 15274, 38005, 107494); one has a floor below beside it by its name
(the Canyon Floor 6790). Hand statements doing it by hand: HS.33-HS.36 only (the Canyon; HS.5-8, 22, 29-32, 37 are valleys,
canyons and waterfalls with no deathtrap). Size S-M as planned.

Packages 5 + 20, built (2026-10-24, branch feat91/5-chasms; not landed, no release): ONE fall rule. Client:
SpaceRulesMap.death_kind() (space_rules_map.gd, beside deathtrap(); fire, water, fall, other by the words), fall_cell(),
MapLayout.fall_cell(); tools/settle_input.gd ships `fall_cells` and prints the map's counts. Bake: bake/falls.py, the only
place of walk_kind() (a step into a deathtrap is a death step, never a walk: side_facts.py and land_features.py give no face and
no order on that side, the fall's lip owns it), fall_groups() (chasms of touching fall cells; `above` the rooms stepping in,
`below` the rooms beside it sharing a name word), fall_edges() (story inequalities: each room stepping in stands the depth over
the floor below; story_begin(fall_cells=)), bed_level(). surface_features.trap_features() takes fall_cells instead of its own
word gate (DROP_WORDS deleted): a lip cut on every plated side against a fall cell (far walls included), the bed over the fall's
cells at the floor below, else DROP_DEPTH under the lowest lip, at least 6 under every lip, its edge wandering 3 units
(BED_WANDER; the old rect was a square hole); the lip on FIX.268's natural face line (lip_line(): face_line.toward(), bounded by the plate; the coordinator's ask); pits.fill() and --verify hold the beds (pits.beds_of()). Depth by the scale class
(FEAT.104) not read: DROP_DEPTH by the words (crevice 9, cliff 14, drop 12); a note for package 9. HS.34 and HS.35 removed (the
rule states them: 4 chasm edges, 6572/6573/6575/6576 over 6790); HS.33 (one floor, the user's words) and HS.36 (6577 over 6791,
diagonal to the chasm) kept: a trial without them left 6791 at 8.5, 6577 only 4.2 over it. Trial bake: 30 lips and 17 beds on
the land (main: 3 lips); Canyon trail 14.1-16.2 over the floor 2.1; verify passed. Tests: tests/test_falls.py (walk_kind,
side_facts' death sides, groups, edges, story_begin, bed_level, side_toward), tests/fall_rule_smoke.gd (fast tier). Not done:
deathtraps not falls stay as before (no water/fire look); falls with no room stepping in still get lips from the rooms beside
(119692 Impassable Mountain, 119695/6); the peak 38005 still reads boxy after the lip moved (its square snow cap and flat top, not the lip: a look for the user); the lip's dressing (broken ground, loose stones) is package 9's/18's client work.

Package 16, Barrier words per side (2026-10-24, branch feat91/16-barrier-words, pushed, not landed): done as a tool and
data, nothing drawn changes. tools/barrier_words.py reads each barrier sentence of the map's descriptions per compass side
it names into data/sides/barrier_words.json (side -> kind, evidence sentence, height, dense); tests/test_barrier_words.py
(the BARRIER-WORDS.md sentences, MAPEDIT.9's 15161 south = rock_slope). Census: 3393 rooms with barrier words, 1924 sides
in 1448 rooms (growth 649, bank 265, cliff 193, rock 172, thorns 135, mountain 112, wall 88, chasm 71, ...); 1470 clauses
name no side, 210 no barrier word, 31 diagonal only; against readings_sides.json 1054 sides agree, ~128 conflict (59 rock
drawn where the words say bank); 796 sides would change coarse kind if the words decided (628 of them now the terrain
default). Details in docs/tasks/natural-separators/BARRIER-WORDS.md "Per side". No bake needed; packages 11/17 decide.

Package 17, The default for undescribed sides (2026-10-24, branch feat91/17-side-defaults, pushed, not landed): a tool and
data, nothing drawn changes. tools/side_kinds.py gives every closed side of an outdoor room one kind of package 16 and its
reason, first that holds: the side's words (16), its reading's finer kind (readings_sides.json), the words of the room
across for the facing side, else a default by the two rooms' terrains (symmetric): mountain + water cliff, mountain
mountain, cave rock, town + water wall, water + water rock, shallow marsh, water + land bank (the river bank as the steep
earth cliff), hills bank (the hill scarp), town/building wall, forest growth, brush thorns, field/road hedge. Into
data/sides/side_kinds.json; tests/test_side_kinds.py (terrain pairs, symmetry, order, every closed outdoor side exactly
one kind with a reason, shipped table). Census: 22,316 closed outdoor sides in 13,530 rooms; default 18,678, words 1,802,
reading 1,006, words across 830; bank 4765, hedge 4553, growth 4497, wall 2521, mountain 2520, thorns 912, cliff 868, rock
733, marsh 546, rest under 120. 8,678 sides would change drawn kind: rock -> bank 3403 (hills, river sides), hedge -> bank
936, hedge -> thorns 626, hedge -> wall 452 (fields by houses), hedge -> growth 439, rock -> marsh 415 (swamps), hedge ->
rock 272, growth -> bank 250, rock -> mountain 204, rest under 150. Table and examples in BARRIER-WORDS.md "Default". No
bake needed for the kinds; package 11 draws from this table.

Package 17 round 2, Candidates, evidence and a seeded pick (2026-10-25, branch feat91/17-picks, pushed, not landed; the
user: "more variation ... dependency on terrain around ... first list all possible options, then provide ways to
eliminate or select"; and "I will sometimes give my opinion on what this or the other line ... should be ... prefered"):
tools/side_kinds.py replaces the default step. Per edge (both copies of a side agree): a candidate table by terrain pair
(two new kinds, reeds and shore), then evidence functions strongest first, hand > words > reading (deciding) > water's
kind > drop on the shipped height.bin > settled / wild / marsh near / high country (within 2 cells), the chain as the
reason; then runs along a border (same context, straight through junctions, round free corners) draw one kind each by
weight, seeded by the run's first room key and side. Hand lines: data/overlays/sides_hand.json (ships empty), written by
`tools/side_kinds.py --add-line`. Census and three areas for the user's eye in BARRIER-WORDS.md "Candidates, evidence
and a seeded pick". No bake; nothing drawn changes; package 11 draws.

Packages 6 + 7, Face kind and hills as earth cliffs (2026-10-25, branch feat91/6-7-faces, pushed, not landed; trial bake
only). Package 6: bake/face_kinds.py, the one place a face's kind is decided, runs last in the planes stage (after the
contract). Every point on a cut or on steep land (a step of 1.6 to a neighbour) beside a room gets a kind: the edge between
two cells nearest the point across its fall, the point moved by face_line.warp() (FIX.268's wandering line), and edge_kind()
of the rooms in its two cells, first that holds: ice words -> ice; MOUNTAINS / TUNNEL / CAVERN on a side, a fall, a massif ->
rock; the side table's kind (data/sides/side_kinds.json) where the hand, words or a reading DECIDED it (rock, cliff, mountain,
rock_slope, chasm -> rock, others soft); hard words in a room's description -> rock; else sandstone words -> sandstone, or
earth. Not used, on purpose: a reach of "mountain country" round MOUNTAINS rooms (it took BANKS.md's own complaint rooms,
8517 Rolling Hills and 118763 Grassy Hills, as rock) and the side table's seeded pick (a hill's "cliff" by chance stays the
hill's earth cliff). Open land with no room either side is left to the slope rule (rock, as before). The kinds are shipped
as faces.bin (world.json `surface.faces`): RG8 at two texels a cell, R the share of earth, sandstone and ice among a texel's
tagged points, G their tint (0 earth, 128 sandstone, 255 ice); a texel without tagged points takes its neighbours' sums, two
texels out, so a kind runs on into the open land's steep ground beside a room and fades there. 41 KB on disk, 6.6 MB on the
GPU, no copy in the client's memory (WorldSurface drops the image once the texture is made); cuts.bin stays R8 (a first round
put the kind in a G byte of cuts.bin: +52 MB client memory, dropped). verify.py: faces.bin's size and every cut had a kind
(`surface.faces.untagged_cuts` 0). The land shader reads it once a vertex on every ring and in the LandBake chunk (two vertex
reads: the map, and a noise moving the read by up to 7 units, so a change of kind wanders and never follows a texel or cell
line) into face_kind (earth, sandstone, ice shares) and face_span (the land's top and foot round the vertex, from the slope's
four reads). soft_face() recolours a face's rock where a share is: ochre / orange strata level in the world, tilted a little
and parted by thin dark seams, a damp foot, the turf and roots hanging 0.3-1.2 over the crest in tongues; called from
mountain_point() (Forward+ / Mobile, live and baked land), face_rock() and the flat rock (Compatibility). Cost: per pixel two
noise reads and about 30 ALU on soft-face pixels only, behind a branch, three adds elsewhere; per vertex two texture reads.
The far rings read the same map, so faces past ring 0 take their kind too (the first round's far-grey gap is closed).
Package 7: planes_faces.FACE_DROP_OF {"hills": 1.5} (face_drop()), ANGLE_EARTH 78 for an unwalked side whose higher room is
hills with no word, fact or stony land (was 40, or 75 from a drop of 8), FACE_RAMP_OF {"hills": 0.5}: face_bands_step() brings
a hill face's band in whole by 2 units of drop. Tests: tests/test_face_kinds.py (the rule, the tagging, the map, the slope rule
on made-up pairs).
Evidence (desktop): trial bake storage/tmp/feat91-6-7-trial3 (faces.bin rewritten with the final code; verify passed, every
cut has a kind); the map tier on it with --no-cache 140 of 140 (first round); quick_gate passed. Census on the trial: cut edges
rock 11060, earth 8109, sandstone 207, ice 167; steep points beside rooms rock 51313, earth 39137, sandstone 1020, ice 728;
edges decided by terrain mountains 2318, hard words 1960, the side table's decided kind 557, a fall 114, caverns/tunnels 108,
ice words 63, earth 5755, sandstone 133; 102665 open-land edges left to the slope rule; 40793 texels with a soft share.
Captures (off screen, before = main's world, after = the trial) in storage/tmp/feat91-6-7/pairs-round2: the BANKS.md grey walls
(118776, 261, 18533) and the forest stream bank 13771 ochre strata, the change at 13771's open-land edge now fading over the
noise; the Redhorn 15166 unchanged rock. The orange patch in 8517's view is in 8521 Hills: one-point spikes of the trial land
(63.7 and 64.0 among points at 58-59, a 5-unit blade) and a 1.5-unit dip beside them; their tagging is right by the rule (a
hills room's steep land), the spikes are a land defect that used to hide in the mountain-edge rock's grey.
Package 7 moved the land little: 245 hill sides became C (168 S>C, 77 T>C), but a gradient band cannot stand a 1.5-3.5 unit drop
steep (the max step across such a side went from about 0.5 to 0.9 of 2 units). Proposal for the user (not built): real
one-sided hill scarps by laying a cut along a hill side the slope rule makes C, as word_cliffs.apply() lays a word cliff's
(the high room's plane held to the cut line on the natural face line, the low room's below; no floor changes). On the trial,
hill rooms have 1547 C or T sides: by drop 1.5-4 units 454 (312 still soft: their steepest step under 0.6 of the drop),
4-8 units 658 (288 soft), over 8 units 435 (18 soft); so about 620 sides would change, all unwalked (walks, doors and bridges
keep theirs as the word cliffs do). Risks: blades and pillars where two cuts meet at a corner (shape_checks' blade census),
corridors beside a new cut, one full release. Also left: level hill pairs as cuestas, the bench and scree (package 7's rest),
hollows, roots and the dressing (package 8).

Package 4, Growth barriers (2026-10-25, branch feat91/4-growth, pushed, not landed): a growth side (accent "trees": a forest
room or a wood_edge reading; or a hedge in a BRUSH room or of a brush/thorns side kind; RoomBorders.growth_side()) is laid
out by GrowthBarrier.plan() (src/runtime/rooms/growth_barrier.gd, reworked from track A's first round) and drawn through BarrierBatch
by RoomBorders.build_growth_run(): crowned trees behind leaning 5-15 degrees, a dark overlapping core 2.4 high and more (no
gap over 0.8), bare stems and deadwood snags just in front of it leaning 10-35 degrees, alternating (no third single the same
way), most in pairs crossing at 0.4-0.7 of their height, brambles, fallen trunks diagonal 30-60 degrees to the line with their
root plates toward the room, low scrub; the line wanders 2.2-4.0 in from the cell line, nothing evenly spaced; an exit keeps
a 2.6-3.2 gap, flanks 0.6 taller, no stem leaning into it. Stems, trunks and brambles are generated (src/runtime/rooms/growth_stems.gd,
3 variants each, shared through MaterialLibrary.shapes().built(), drawn as kit pieces); one mesh a layer a side (core, scrub,
up to two trees, stem, trunk, bramble); only trees and core cast shadows (BarrierBatch SHADOW_TREE / SHADOW_NONE). The old
row of upright trees and its logs are deleted; field hedges, the bands (old-bands path, native twin) and package 17's table
untouched. A visible branch door's heap is domed (growth_doorway.gd BRANCH_DOME). Rule test tests/growth_barrier_smoke.gd
(fast): lean ranges, alternation, crossing height, uneven spacing, off the cell line, line wander, clarity and exit gap.
Measured on the desktop, off screen (raw and captures in storage/tmp/feat91-4/, captures/ side by side), before = ae8cc5e6d:
- walk Bree + Fornost, barrier nodes built (BARRIERS): Mobile 1023 -> 1226 and 477 -> 560, Forward+ 1053 -> 1232 and
  477 -> 560 (+17-20 %); room.side.land ms headless 651 -> 958, Mobile 786 -> 867, Forward+ 517 -> 604 (one run each, loaded
  machine: +10-47 %, ~45 pieces a side through Placement against ~12);
- one view, barrier draws (base - borders_off) Mobile / Forward+: forest 114287 73 -> 64 / 142 -> 102, brush 114041 89 -> 91 /
  93 -> 106, wood edge 12046 107 -> 79 / 147 -> 108, Forest Hills 1417 56 -> 55 / 134 -> 99, Bree 58 -> 58 / 58 -> 52, Fornost
  road 27 -> 25 / 44 -> 44; barrier nodes 811 -> 1034 (114287), 642 -> 781, 283 -> 326, 466 -> 479; shadow casters 811 -> 474;
  triangles 0.76 M -> 1.79 M at 114287 (the core's hedge masses; GPU ms in the noise on the RTX 3060 Ti).
Not done: the old-bands path's growth (side_kind_bands thorns/brush, native band_body), field hedges, package 17's kinds,
the laptop walk.

Package 4 round 2 (2026-10-25, the user on the captures: "secret exit is very visible - will it also open/close? ... how
does it look like in mirkwood? Fangorn? - how does it work with the new trees kit? - may be worth another performance
setting?"; then "swinging to side is fine"):
- Secret exit (MapPresentation.secret_door(): the map's HIDDEN door flag): reads as the barrier until opened.
  GrowthDoorway.hang_screen_leaves() closes the gap with the barrier's own core masses (band shade) and leaning, crossing
  stems a little thinner (SCREEN_GIRTH 0.75, the one hint); flanks no taller than the core (SECRET_FLANK, at least 2.4).
  Open/close already existed: the screen's two halves are DoorLeaf/DoorLeafB hung by RoomDoors.hang_leaf(), so DoorState
  (MUME's printed door state through MMapper.Room.Door) swings them aside and back like any leaf. There is no separate
  "found" state on the client: a hidden door in the map is drawn; discovery hides unentered rooms as before.
- Trees setting: the growth side's crowned trees go through NatureKit.trial_swap_pool() for both looks (the thicket's too
  now), so Classic / Kit 2k / Kit high choose them; trees and core cast by the Tree shadows row (cast_tree_shadow()).
- Graphics > Barrier detail (GraphicsSettings.BARRIER_DETAIL_*, INDEMMA_BARRIER_DETAIL for a run): Auto (Full on Forward+,
  Light on Mobile and Compatibility), Full, Light. Light: no scrub or brambles, core masses 1.4x wider (fewer), stems 1.5x
  apart. Mobile, one view: forest 114287 barrier triangles 1.79 M -> 0.93 M, nodes 1034 -> 746, draws 62 -> 53; brush 114041
  1.15 M -> 0.61 M, nodes 781 -> 602, draws 81 -> 70. room.side.land over the walk 114287 > 114041: 1931 vs 1926 ms (no
  measurable gain in build time on the desktop; barrier nodes built 1321 -> 946).
- Captures (Mirkwood edges 113980, 114244, 9762; Fangorn 20476, 113238, deep 21123; the secret 2081; Classic vs Kit 2k at
  12046) in storage/tmp/feat91-4/r2/captures/. A capture with a renderer.cfg in its data dir drew no land, so Kit high was
  not captured; Kit 2k (INDEMMA_TREE_TRIAL=1, the file's set) was.

Packages 10 + 19, Rock barrier masses and fewer loose boulders (2026-10-25, branch feat91/10-19-rocks, pushed, not landed; first
round, schematic: generated rocks cached by seed, existing kits, no Meshy). The user: "Rocks between rooms bigger and bulky, reaching
into the exterior behind where there is space".
- Land (bake), one rule each. tools/side_facts.py terrain_facts(): a closed side of a HILLS or MOUNTAINS room whose kind in package
  17's table (data/sides/side_kinds.json) is mountain, cliff, rock or rock_slope, with NO room across, gets an "up" fact of source
  "terrain", the weakest (after the words and the catalogue's walls; planes_faces_stage.py merges it, PF_TERRAIN_MASS=off leaves it
  out; it orders no pair: room_planes.py and planes_region.py treat it as a rise). Heights: mountain 6-10 at 70 degrees, cliff 5-9
  at 82, rock 4-7 at 65, a hill room's 0.8 of that, a boulder slope (15161 south, MAPEDIT.9) 3.5-5 at 50 degrees. The existing side
  strips build it (free land only; the rocky branch's knolls, crags and broken back; about 12-25 units in). No mass on a room with a
  way up or down, nor where the cells it reaches (NEAR_BEYOND: the room's neighbours along the side, the cell beyond and its two
  along it, the one further out) hold a house, a cave, a town or a room of a way up or down: the first trial ran masses under
  Gware's Retreat 17531 (town_sides_smoke), into the mineshaft 111816 (cave_wall_foot_smoke) and moved the stand by 7829's stair
  (figures_ground_smoke). Between two rooms of rock or the mountains the border ridge is a fin (bake/surface_borders.py
  fin_class(): 3.2-3.6 high, up to 0.95 of its half width instead of 0.6, its top broken by mountain.py crags(); a step's lip keeps
  its old height). Census on the map: 416 sides (mountains mountain 143, cliff 40, rock 26, rock_slope 1; hills rock 150, cliff 30,
  rock_slope 25, mountain 1); left out: 1914 with a room across (the fin's), 509 near such rooms, 50 with words already. On the
  final trial land: 292 hold half their height or more past the side, 18 less, 45 not measured (a pair, no free land), 61 off the
  land; border relief highest 4.4 (main 2.4). Tests: tests/test_terrain_mass.py.
- Drawing (client). A mountain side's rocks and a drop's lip (RoomBorders.ROCK_RUNS, build_rock_run()) are BarrierRocks.plan()
  (src/runtime/rooms/barrier_rocks.gd): clusters of 3-5 overlapping rocks (a big one 2.5-3.4 high, the clarity rule's 2.4 at least; one or
  two leaning on its flanks, overlapping a fifth to two fifths; a bulky one behind; Full only: a foot stone or two), the next
  cluster starting before the last ends (no gap over 0.8), each cluster stepping in or out (never a row), middles 1.4 or more off
  every cell line, inner edges at most 5.0 in (the walkable middle clear), an exit's middle 5.6 either way clear, its flanks
  taller; a lip's rocks 1.3-1.9 (the drop is the barrier; taller ones stood over the head of one below and the camera met them,
  camera_keep_out_smoke at 15261). A boulder slope (the words' scree) is rows of rock rising in size toward the side, drawn at the
  foot of the land's slope even where the land steps (cliff_side() is false for it): 15161 south now reads as fallen boulders.
  Rocks over a drop's edge are left out (over_an_edge(), redhorn_pass_smoke). The rocks: 16 generated variants (an icosphere
  chipped by 9-13 flat cuts, a tilted bedding top; 320 triangles, 80 at Barrier detail Light), a side drawing 4 of them (at most 4
  batches), shared through MaterialLibrary.shapes().built(); one material, RockMass.rock_material(): the land's own mountain rock
  picture laid three ways in world space, so boulders and the land's faces read as one rock; shade and tone in the instance colour
  (BarrierBatch, SightLand). Light: 3 rocks a cluster, no foot stones, low-poly meshes. Hills' cairns and dry-stone walls are
  untouched (package 7), as are the old bands outside the baked box. Tried and dropped: clusters on the mass's crest past a free
  side (they hung off the mass where the room's ground reading ends; borders_smoke's off-line rule; the land is the barrier there).
- Package 19: TerrainDressing.dress_high_country(): the crag trios of stretched pieces are gone; a mountain room has one group of
  rock (two when craggy), a hill room one or none, each 3-5 (hills 2-3) boulders at one even scale round a big one (no crag pieces:
  they stand as obelisks stretched or not), its stones at its foot; the groups as far apart as the room allows (group_spots(), two
  points make no row); loose stones 16/7 -> 6/2 (mountains), 12/5 -> 4/2 (hills). A room with a boulder-slope side keeps its rock:
  its group stands by that side and two piles of boulders and stones lie along it. 2,541 HILLS + 1,308 MOUNTAINS rooms (less the
  hand massifs). Rule test tests/barrier_rocks_smoke.gd (fast): clusters, no gap, exit gap, off the line, wander, slope rows,
  meshes and their Light twins, 4 meshes a side, groups apart.
- Measured (desktop, off screen, frame_cost_probe borders_off, before = main on the shipped world, after = this branch on the final
  trial; raw in storage/tmp/feat91-10-19/{before,after}-fc-*): border nodes / triangles, barrier draws (base - borders_off):
  Mobile (Auto = Light) 15161 473 / 200k -> 233 / 131k, draws 50 -> 16; 8638 759 / 242k -> 487 / 164k, draws 96 -> 62.
  Forward+ (Full) 15161 473 / 200k -> 337 / 329k, draws 86 -> 14; 8638 775 / 270k -> 737 / 599k, draws 264 -> 106.
  GPU ms (base_end, one run each, noisy): Mobile 15161 8.7 -> 8.9, 8638 7.3 -> 8.8; Forward+ 15161 12.0 -> 11.9, 8638 7.9 ->
  16.7. The rock shader's three-way picture costs per pixel (borders_off saved 2.3 ms at 15161 in an earlier run); if the laptop
  finds it dear, Light could draw the rocks in the plain palette shader. Full's triangles double (320-triangle rocks).
- Captures (xvfb, Forward+, before | after): 15161 the boulder slope (orbit and eye), 8638 and 15166 mountain-pass sides, 167 a hill
  side with nothing across, 7775 a room that had today's crag trio: storage/tmp/feat91-10-19/captures/ (*-side-by-side.jpg). Looks
  for the user: the rocks are grey textured masses now, not dark flat stones (some cool-toned); at 167 the hill's mass reads as a
  big rounded grassy mound (its face as an earth cliff is package 7's); the orbit camera stands closer where masses rise.
- Redhorn, the coordinator's two items (2026-10-25). (1) 15251 east, the deathtrap 15252 Bottom of a Crevice (the user: "Redhorn death
  trap - isn't it a fall?"): a hand raise's `through` let the 15279 west and 15254 north walls cover the fall's cell. Rule: a fall
  cell (settle_input's fall_cells) is never covered by a raise, `through` or not (area_solve.raise_land(), a refused `through` is
  reported); the two readings dropped from data/world/bake.json with the user's words; tests/test_falls.py RaiseStopsAtFall (the
  rule, and no raise in bake.json runs through a room). (2) 15257 north, the hidden "looserocks" door (the user, MAPEDIT.11: "where
  are the rocks?? They are like knee high and then there is none left and right of it"): a rock side whose way out is a hidden door
  keeps its rock run up to the door on both sides at full height (BarrierRocks.HIDDEN_HALF 2.0, never a lip's height; the batch
  carries border_door), one rule for every such side; barrier_rocks_smoke holds it. origin/feat91/18-openings (the door as a rock
  screen) is NOT merged: it predates package 13's BorderSite, so it needs porting by its owner; its screen fills this gap once on main.
- Trial bake: storage/tmp/feat91-10-19/trial-bake3 (verify passed; trial-bake and trial-bake2 were the rounds before the near-room
  rule). Map tier on it (--no-cache): MAP_TIER_RESULT.
- Meshy candidates (round 2, not made): a weathered granite boulder set (3-6 m, flat bedding faces, lichen), a tall broken crag
  stack (strata, 5-8 m), a scree/talus apron (fallen blocks on a slope, for boulder slopes like 15161), a rock fin with horizontal
  strata (between two rooms), a mossy tor for hill tops.
- Not done: the old-bands path's rock sides; the face kind (package 6) so hill masses read as earth; the double build of a shared
  side (package 11); masses beside stairs and enclosed rooms (509 sides: they need the strips to see those rooms, not a skip);
  the boulder slope's land has no scree texture.

Package 3, Kit preload (2026-10-25, branch feat91/3-preload, pushed, not landed): BarrierPreload (src/runtime/world/barrier_preload.gd,
MapWindow.barrier_preload) makes every barrier mesh ahead from the window's first frame, while the map loads (they need no map):
the files of the pieces not made yet read on the loader's threads, two at a time (as KitWarmer reads), then on one worker the
pieces' meshes (NatureKit.from_scene()), the hedge crowns and masses (crown_of(), clump_of()) and the growth stems, trunks and
brambles (GrowthStems.make()), the same functions the on-demand path now calls; taken into the caches on the main thread
(NatureKit.adopt(), GrowthStems.adopt()), never over a mesh a room made first. The worker reads no static state and no tree; what
it asks the RenderingServer goes through the server's queue to the main thread, and drain() syncs the server while it waits.
Barrier pieces are now NatureKit.barrier_pieces() (bank rocks, hedge plants, crown trees, every part of the masses, foot stones,
RoomBorders.ACCENTS), and the crown, mass and stem making is labelled kit.mesh.barrier too (package 1 counted only bank rocks and
hedge plants through mesh()). INDEMMA_BARRIER_PRELOAD=0 off; off under the headless display ("1" runs it inline: the tests). Found on
the way: a load() on the worker leaked a RefCounted a file at exit, and 48 reads asked at once hung a start (the loader's threads
are the pool's, waiting on the main thread's queue while it waited on the pool): hence the loader's threads and two at a time.
Materials: no change needed; every barrier surface, as BarrierBatch draws it (palette.gdshader on its format), is a shipped
warm-up kind (data/render/warm_kinds.json), checked by the smoke; `--warm-record` walks over Bree + Fornost and a forest, brush,
wood edge and Forest Hills route met no barrier kind the shipped list lacks.
Measured on the desktop, off screen, cold user:// (warm-up on), Bree + Fornost walk, A/B in the same build by the switch (raw in
storage/tmp/feat91-3/; ms summed over the long-frame log of the whole run, start and walk):
- kit.load.barrier / kit.mesh.barrier: Mobile 49-51 / 65-87 ms in 6-9 long frames off, 0 / 0 in 0 on (3 runs); Forward+ 53-319 /
  133-147 ms in 13-14 long frames off, 0 / 0 on (2 runs each). They were all in the start's frames: the walk itself (FILLSTATS)
  had none either way (the start's window builds the first barrier of each kind), so package 3's gain is the start's;
- the preload: 79 meshes, started 7 s into the start, done 5.4 s later (worker 714 ms, main thread 3 ms), the load 44 s;
- long frames unchanged within the noise (load 3-8 on the machine): walk over 100 ms Mobile 1-4 off / 3-5 on (one on run under
  load, 76), p95 56 / 57-64 ms; Forward+ 4-34 / 5-10, p95 59-68 / 52-70; the start's worst ~0.9 s both (the warm-up's view).
Contracts: room_fingerprint --flat against origin/main 0 of 3093 rooms differ (with and without INDEMMA_BARRIER_PRELOAD=1). Test:
tests/barrier_preload_smoke.gd (fast): every barrier mesh made ahead, the same as made on demand, a mesh made first kept, run once,
every kind shipped for the warm-up. Not done: the growth side's crowned trees (NatureKit.TREES pools, the trees trial's swap) are
not preloaded (the woods' dressing makes them first); the laptop walk.

Package 13, Placement off the main thread (2026-10-25, branch feat91/13-placement-thread, pushed, not landed): a land border's run
reads only a BorderSite (src/runtime/rooms/border_site.gd) taken on the main thread: the land through a frozen copy (GroundHeight.frozen(),
Placement.frozen_ground(): the images, which nothing writes once loaded, and the transforms between as values; the live GroundHeight
is re-attached in place when the land loads, so the worker never reads it), the holder's frame into the room, kept_clear, the ways'
spans, the bank's wetness, and every mesh and kit size the run may ask for. RoomBorders.plan_border() lays the pieces out as data
(growth, natural, built: the same Placement calls as before on a scratch node off the tree), lay_border() hands them to BarrierBatch
with their materials on the main thread. A room built in steps (RoomPlans) defers a growth or natural run's plan to the plans' worker
(defer_border(); GDScript with the lane held, warm_sites() in RoomPlans.warm() for godot#124010) and finish() lays the batches where
they would have stood (BarrierBatch.commit(at)); a room woken first plans a fresh site there. Built runs (walls, fences) stay on the
main thread (their steep-ground fallback needs the count at once). One path either way: a room built at once plans the same site on
the main thread. The node-walking helpers (along_in_room, in_kept_clear, off_the_lines, add_piece, _border_extra) are gone. Where
the time went first (labels split, headless walk): of room.side.land 1094 ms, 901 ms was the run's piece loop in rooms built in steps,
26 ms GrowthBarrier.plan, 38 ms the batches' commit, the rest setup; no land border was built at once on the walk.
Measured on the desktop, off screen, Bree + Fornost walk plus the forest walk 114287 -> 114041, before = origin/main 8a8dc6ce6 (docs
only past 452baad2b), ms summed over the walk (FILLSTATS), raw in storage/tmp/feat91-13/, machine load 3-8 (other sessions):
- headless: room.side.land 1987 -> 591 (pair 1, base loaded) and 1012 -> 403 (pair 2, quiet: -60 %); room.build 3638 -> 3013,
  p95 36.0 -> 29.8 ms, worst 96 -> 90, over 100 ms 0 / 0 (pair 2);
- Forward+: room.side.land 1328 -> 490, room.build 5485 -> 4306, p95 69.6 -> 56.2, worst 386 -> 142, over 100 ms 20 -> 4 (one pair);
- Mobile: room.side.land 991 / 1120 base, 1041 / 793 after (two pairs, the after runs under load 5-8.5, p95 75-102 against 61-65, so
  their frame times are not an A/B). With a renderer the main thread's share left is the batches' MultiMeshes and the setup
  (668 ms of 793), late plans of woken rooms 69, rooms built at once 56: the placement is off, the commit is now the cost.
Contracts: room_fingerprint --flat (sample round 1917, 117184, 117089, 116867, 114287, 114041, reach 2) against origin/main 0 of 2942
rooms differ built at once, 0 of 2942 built in steps (--steps: the worker's plans); two --steps runs 0 of 2942 apart (determinism; a
--reverse run differs in 30 cave rooms' wall kits, no border piece, the order dependence main has). instance_cache_smoke (contract 4),
reach_preload_smoke (contract 7), borders_smoke, side_kinds_smoke, band_line_smoke, growth_barrier_smoke, growth_doors_smoke,
placement_contract_smoke, architecture_smoke pass. Not done: the laptop walk; the commit (MultiMesh making) is the next main-thread
share; the bands' and hedgerows' runs (RoomHedges, old-bands path) are not on the site.

Package 8, Face families (2026-10-25, branch feat91/8-faces on feat91/6-7-faces, pushed, not landed; trial bake only). The user,
2026-10-25, on two photos (an eroded river cut bank: dark soil, roots and grass over the lip, an undercut at the water; tall white
chalk sea cliffs: vertical grooves, a green top, a pale shingle foot, mist): "is this the one new earth face? May be we could have
more forms and textures?", then "Hollows, undercuts, hanging roots and scree ... This is almost the biggest win there." Built as
face FAMILIES, each picked by where it stands, four seeded variants each:
- The rule (bake/face_kinds.py, still the one place): per face edge its drop (the land 4 points either way across the fall)
  and its water (water.bin's reaches: river, shallow, course running, lake still; the sea from classes.bin by sea_mask.py's rule),
  then first that holds: ice words; MOUNTAINS / TUNNEL / CAVERN, a fall, a massif -> rock; the side table's decided rock kinds ->
  rock; chalk words (chalk, limestone, white cliffs/rocks) -> chalk; the sea beside and a drop of 6 or a cliff top's words over the
  sea (readings_sides.sea_cliff(), the rule SeaCliffs draws by) -> chalk; hard words -> rock; sandstone words -> sandstone; running
  water: a drop of 5 or less -> cut bank, more -> sandstone (the river cliffs of the 2026-10-23 photos); HILLS in a dry region
  (eriador, dunland, rohan, trollshaws, isengard by regions.json's areas) -> sandstone; else clay (package 6's "earth", now a grey-
  brown loam). The variant is seeded by the edge (variant_of()). faces.bin stays RG8 at two texels a cell (6.6 MB on the GPU): R
  the soft share, G 32 * family + 8 * variant + 4 of the texel's most common soft family; heights.json `faces` per room ("nB2wS0":
  side, family letter, variant; +170 KB on 2.27 MB) for the client's dressing. verify.py's faces.bin checks unchanged.
- The land shader (world_terrain.gdshader): face_kind_at() reads the four texels round a vertex with texelFetch (the family is a
  number a filtered read would blend into another) and weighs each into its family: varyings face_kind (clay, sandstone, bank,
  chalk) and face_more (ice, variant). soft_face() per family: clay barely layered, rain gullies, grass tufts, a slumped grassed
  foot; sandstone ochre to red (the variant reddens and thickens the strata 0.8-1.7 of 1.3), seams, small hollows in the softer
  middle of a layer with a pale rim, the undercut's shadow at the foot; cut bank dark soil, root strands of uneven length from the
  lip (2.2-4.6 a unit by the variant), a wide grass overhang, a dark wet undercut at the water; chalk white in vertical grooves
  (1.1-2.6 apart), thin flint bands, a pale shingle foot and a little mist; ice as before. The lip hangs 0.3-1.6. The patterns
  along a face are read on world x and on z and blended by the face's facing (biplanar): a turning axis far from the world's middle
  broke them into specks (first round).
- The land (tools/planes_faces.py cut_bank(), planes_region.side_kinds_step()): an unwalked side of natural forest, hills or field
  over a room of WATER / RAPIDS / SHALLOW is a face from 1.2 of drop at ANGLE_EARTH 78 (whole by 0.5 more), not the 40-degree slope
  a plain's water side had. On the trial: land-water sides C 336 -> 438, T 56 -> 68, S 1573 -> 1459; 670 fine points moved over a
  unit (max 7.5). As package 7 found for the hills, a gradient band cannot stand a 1-5 unit drop steep: the cut edges by water did
  not grow (bank cut edges 22), so the cut bank's look shows where the land was already steep; most river banks stay grass slopes
  (captures bank-268, bank-13771). Real cut banks need package 7's proposal (lay a cut along the side as word_cliffs.apply() does)
  extended to water sides: a decision for the user, one full release.
- Dressing (src/runtime/rooms/face_dressing.gd, FaceDressing; called where RoomBorders.build_land_border() leaves a cliff side bare): the
  room on top of a clay, sandstone, cut bank or chalk face stands bushes, tufts and on sandstone 1-2 pines back from the crest; the
  room at the foot its apron: ochre scree on sandstone, stones, bushes and grass on clay, pale shingle on chalk, reeds and grass by a
  cut bank (none in a water room). Each room its own half, so an edge is dressed once; laid as a BorderSite (package 13) and drawn
  by lay_border() through BarrierBatch, off the cell line, off the face (on_a_face()), off ways and kept-clear footprints; counts by
  the variant; Barrier detail light: half the pieces, no tufts. Rock and ice stay bare. SeaCliffs: a chalk sea cliff's face and its
  fallen and edge stones in a chalk tone. Test tests/face_dressing_smoke.gd (fast).
Census on the trial (storage/tmp/feat91-8/census.json): face edges rock 4962, clay 2909, sandstone 929 (dry hills 461, river
cliffs 377, words 91), cut bank 1959, chalk 194 (words 182, sea cliffs 12), ice 63; room sides rock 8613, clay 5012, sandstone
1693, cut bank 3750, chalk 366, ice 113; texels with a soft share 41,450 (clay 21160, bank 12017, sandstone 6493, chalk 1445, ice
335); variants even (e.g. clay 748/728/708/725); every cut has a family.
Cost: per vertex 4 texelFetch of faces.bin (was 1 filtered read) plus the wobble read as before, on every ring; per pixel no new
texture read (the two noise reads of package 6), arithmetic hashes for the patterns: about 50-70 ALU on a soft face pixel of one
family, up to twice that in the blend between the x and z readings or between families, behind branches; nothing on other pixels.
Faces past ring 0 pay the same. The GPU A/B (frame_cost_probe --alt-land with faces off) was stopped by the machine's restart and
not rerun: measure on the laptop before landing. Dressing: 5-15 pieces a dressed side, one MultiMesh a mesh (BarrierBatch).
Evidence (desktop): trial bake storage/tmp/feat91-8-trial (release.sh --out, 1061 s, verify passed); captures before (main's world)
and after in storage/tmp/feat91-8/before and after (eye level and orbit): sandstone 118776 (layers, hollows, pines on top), the Nan
Duin river cliff 261, 18533; chalk sea cliffs 110681 and 255; clay 8517; cut banks 268 and 13771 (hardly changed, see the land
above); Redhorn 15166 unchanged rock. Map tier on the trial with --no-cache (--jobs=3): 139 of 140; borders_smoke failed on its rule "a cliff side stands no piece" (35 cliff
sides with the dressing); the rule now lets a cliff side stand its face's dressing (accent face_*) and nothing else, rerun on the trial: passed.
True overhangs (package 15): the undercut, the hollows' depth and the roots' hang are paint on a height field here; a mesh near the
camera along the soft faces' feet and lips (built off the main thread, the faces from heights.json `faces`) would make them real.
Candidates, not generated (Meshy only after the user's look): Meshy: a hanging root curtain (opaque, low poly), an eroded earth
bank chunk with exposed roots, layered ochre sandstone boulders, white chalk boulders with flint, a flat scree pile, a windswept
gorse/juniper bush, a Scots pine with a flat crown (the trees kit's conifers read nearly black at a distance). Pictures (ambientCG,
CC0, ids to verify): layered sandstone and chalk / limestone cliff sets, dark soil with roots, pale beach shingle (Gravel040 and
Ground068 are already in the arrays).

Package 11, One barrier record per edge (2026-10-25, branch feat91/11-one-per-edge from feat91/10-19-rocks; design and baseline,
client first, the bake part fitted into a later trial by the coordinator).
- Baseline (headless walk, `long_frames_probe --places=bree,fornost`, base = feat91/10-19-rocks d8615e7fa; raw in
  storage/tmp/feat91-11/base-headless.log): BARRIERS Bree sides built 237, shown 128, hidden 109; pieces (batches) built 1143,
  shown 601, hidden 542 (47 %); Fornost sides 105 / 72 / 33, batches 374 / 258 / 116 (31 %); owner flips touching a barrier 214
  and 50; room.side.land 250 ms over the walk.
- The record (surface.json `borders.edges`, one per closed edge, keyed as MapRoomView.edge_key(): "v:x:y:z" / "h:x:y:z"), fields
  the bake writes: `code` (today's letter: R S B G V, X, D...), `kind` (package 17's side kind of the edge: rock, mountain, cliff,
  rock_slope, bank, hedge, growth, thorns, wall, fence, marsh, reeds, shore, water, chasm...), `height` (units the barrier stands
  over the lower floor: the land's relief or mass at the edge, else the kind's least, the clarity rule's 2.4), `material` (the face
  kind: rock / earth / sandstone / ice, package 6's when it lands, else by kind), `reach` ([into a, into b] units: how far the
  barrier may stand into each side's land, 0 into a room's stand area, up to 8 into free land), `mesh_wall` (true where the gap
  between the two stand areas is under 3.2 units or the words name an arch or overhang: the client draws a wall mesh, the land
  cannot), `death_step` (true where a step across is into a fall: the fall's lip owns it, no barrier), `rooms` ([a, b] ids, b
  empty for free land), `owner` (the room whose build seeds it: the lower id among the plated rooms, as shows_over()).
- The client: an edge layer (MapWindow's `Edges`, EdgeLayer) holds each closed edge's barrier ONCE, outside the room build: the
  first room of the pair built claims the edge and its batches are laid into the layer's node for that key (at the room's frame,
  seeded by the edge key); the second room's claim finds it and builds nothing; a room evicted releases its claims, the node goes
  with the last. The node shows while any claiming room shows (discovery), fades with each claiming room's side
  (Chamber.fade_with_side()), and its batches stay SightLand (OrbitRig keeps out). Without the bake record the client reads
  today's facts (side kinds, the land's relief), so the layer can land before the record; with it, the kind, height and reach come
  from the record and the barrier straddles the edge instead of standing in one room.
- Built (client, a8b98eeca): src/runtime/rooms/edge_layer.gd (MapWindow.edges). RoomBorders.build_land_border() claims the side's edge
  before it builds; an edge taken by a room that comes first (the lower id, prefers()) is claimed and nothing is built, else the
  side's batches go into the layer's node (BorderSite/BarrierBatch `edge_node`; the openings of package 18 and the rock runs too).
  A builder that comes later hands over (hand_over()); a freed builder leaves the edge to the rooms still claiming it, as built.
  Only rooms alone in a cell of the world's grid (edge_held()); a miniature's, a space's and places sharing a cell keep a copy each.
  MapPresentation.side_style() reads every room across on the map (not those discovery has drawn): a side's look from the map.
  INDEMMA_EDGE_LAYER=off for the A/B. BarrierBatch.pieces_under() gives a room its claimed edges (`own` false: the other room's).
- Measured (headless walk bree+fornost, same tree, layer on against INDEMMA_EDGE_LAYER=off; storage/tmp/feat91-11/): batches built
  Bree 1161 -> 644 (hidden copies 541 -> 26), Fornost 441 -> 345 (145 -> 12); edges shared (copies not built) 102 and 28;
  room.side.land 231 -> 221 ms, room.sides 1403 -> 1318 ms (one run each). The 26 and 12 hidden left: the rooms not held.
- Smokes: instance_cache (contract 4), reach_preload (7), borders, band_line, side_kinds, redhorn_pass, placement_contract,
  growth_doors, barrier_rocks, growth_barrier, architecture pass; borders, band_line, side_kinds and redhorn read claimed edges,
  instance_cache counts the edges only resting rooms claim with the reach. camera_keep_out at 7647 is still red (2 of 144 poses: a
  rock 3+ high 6.2 from the body); barrier_openings_smoke is red on main too (city_wall and palisade without an opening, FIX.273).
- Next: the GPU walk (frame time, Mobile and Forward+); the bake's `borders.edges` record so the barrier straddles the edge and
  reaches into free land (then 7647's rocks stand back from the line); fade per claimer checked in a capture.

Package 18, Openings in barriers (2026-10-25, branch feat91/18-openings, pushed, not landed; first round schematic, the user:
"please do first round as schematic ... then we will look for models": generated meshes and existing kit pieces only). ONE rule,
BarrierOpening.kind_of(barrier, water, door) (src/runtime/rooms/barrier_opening.gd): a hedge -> gate (two timber posts taller than the
hedge, the gate standing open into the room, a big bush either side), a fence -> gateway (two stout posts, a flat stone at each
foot), a wall -> stile (two standing stones and a worn step stone), rocks / a lip / cairns -> cleft (two tall rocks unlike each
other leaning in over the way, scree at their feet), growth -> gap (package 4's, kept), reeds or a way across water -> ford
(stepping stones wandering to the bank, reeds either side), a door -> RoomDoors as before, a hidden door of natural cover ->
hidden. The clear way is one width for every kind (GrowthBarrier.exit_gap() 2.6-3.2, wider by a road's width:
BarrierOpening.road_on()), and the run either side closes in to the flanks (run_gap(): clear + 1.7, was ACCENT_GAP 5.6 = an
11-unit hole in a low row). Drawn on the land's path (RoomBorders.build_land_border(), through BarrierBatch, accent
"opening_<kind>"); RoomBorders.accent_at() / border_place_of() are accent_of()'s map-only form for the census. Not done: the
bands' path (rooms the land does not hold) keeps its gaps (package 11 draws every edge once); a side whose way is a way up or
down over the ground keeps its route clear (kept_clear), so most hill and mountain clefts and stiles stand no flank there (seen
at 641, 6317: the rule holds, the route wins).
Census (tools/openings_census.gd, map adra-2026-09-20, each room's side, a shared edge twice): 2053 exit sides through a barrier
of rooms the land holds (57,217 more exit sides stand no barrier: open floor shared, "none"); by opening: door 781, cleft 478,
gate 322, gap 231, gateway 100, ford 49, hidden 47, stile 45. By barrier: hedge gate 322 / door 190 / hidden 5; fence gateway
100 / door 141 / ford 2 / hidden 3; wall stile 45 / door 27 / hidden 3; rocks cleft 314 / door 33 / hidden 11; cairns cleft 120 /
door 22 / hidden 7; lip cleft 44 / door 15 / ford 4 / hidden 1; trees gap 201 / door 243 / hidden 16 / ford 1; growth gap 30 /
door 101 / hidden 1; reeds ford 42 / door 9.
Hidden natural doors, counted first (MAPEDIT.11, MAPEDIT.80; HIDDEN from either room, door_look() growth/rock/log/ground, both
rooms under the open sky, an edge once): 220. Loose rocks (a rock door named for several stones, RoomDoors.heap_named()) 9,
a curtain of growth (lichen, moss, ivy, vine, creeper, curtain...) 6; with a leaf of their own 205: growth 179 (no name 31, bushes
8, branches 6, bush 5, vegetation 4, tangle 4, thicket, shrubs, thorns ... : package 4's screen, which reads as the barrier and
swings), rock 21 (hillside, boulder, crevice ...: the boulder rolled aside), ground 5. The rule is built for the 15 the line names
(BarrierOpening.cover_of() "rocks" and "curtain"): RoomDoors.build_doorway() hangs no leaf, no frame, no loose block; the run closes
on a dark, unlit, lumpy gap across the line between two big rocks either side (BarrierOpening.build_hidden()), loose rocks heaped
before it on both faces, or a lichen curtain hanging from a lip of rock resting on the rocks. A hidden boulder, crack or hillside
door (21) keeps its boulder: whether those become a dark gap too is the user's call. Such a door has nothing to swing: DoorState
opens nothing there (the way is walked as before).
Rule test tests/barrier_openings_smoke.gd (fast): the table, the cover names, the clear way, nothing but a step in it and steps
low, flanks and posts FLANK_RISE over the run, the run closing in, nothing on the cell line, a cleft no mirror image and leaning,
the ford's stones wandering. borders_smoke's gap check is the clear way now (ford stones and a stile's step walked over);
redhorn_pass_smoke holds the hidden looserocks door as a dark gap behind loose rocks, no boulder leaf.
Captures (desktop, off screen, Forward+, orbit 16, before = f269c11bb) in storage/tmp/feat91-18/: before/, after/, pairs/ side by
side: hedge gate 4590 north, wall stile 5705 east, rock cleft 5705 north, fence gateway 6818 east, fords 12118 west and 8428 north,
the hidden looserocks 15279 south, the lichen curtain 111364 north.
Candidates for models (round two, Meshy or a kit): a field gate of weathered timber with its hanging and shutting posts (an open
and a shut pose); stout gateposts, timber and stone; a stone stile (steps through a dry-stone wall) and a pair of standing stones;
a cleft pair of tall leaning rocks with scree; flat stepping stones, wet and mossy, three or four shapes; a ford's gravel bar;
a rockfall heap of six to eight loose rocks around a dark hollow; a rock lip with a hanging lichen or creeper curtain (strands
that part); a dark cave-like hollow with a wandering rim.

Package 18 round 2 (2026-10-25, the user on the first round's captures: 15279 "Why did we change a loose-rock door to dark portal
patch? This were two things i didn't like the most about previous barriers - lousy bushes patches 0.3m high and "rocks" lying
around."; 111364 "why the whole bush line disappeared?"; 5705 north "it has to work together with the instance behind it and work
as an entrance"; captures "sometimes taken from a wrong angle"):
- The dark gap is gone (an audit line's idea, not the user's). A hidden door reads as its barrier until it opens: every hidden rock
  door (30: loose rocks, boulders, cracks, hillsides; BarrierOpening.cover_of() "rocks") is a screen of the barrier's own rocks across
  the gap, as tall as its tallest, two halves hung as leaves (BarrierOpening.hang_rock_screen(), RoomDoors.hang_leaf()) that part
  when DoorState opens the door, as package 4's growth screen does; the run closes on it (run_gap() clear + 0.8). A lichen curtain
  (6) is the same screen with lichen hanging over its rocks, standing in the growth's flanks (GrowthDoorway.build_flanks() as for a
  secret growth door: round one had dropped them, the bush line the user missed). Hidden growth doors (179) keep package 4's screen.
- One owner a side: a way into a space (BarrierOpening.portal_way(): a Portal taken that way from either room, a portal model at
  the side, or the room across of another space or frame) is its entrance's, opening "portal": no barrier opening, the run keeping
  ACCENT_GAP off it as before. Of the 2053 exit sides through a barrier 395 are such ways (round one gave them a gate 52, cleft 39,
  gateway 17, stile 9, gap 30, ford 13, door 263...); now door 518, cleft 439, portal 395, gate 270, gap 201, gateway 83, hidden 75,
  stile 36, ford 36. 5705 north (into the temple, 5704) stands no cleft now.
- Most clefts on the land stand no rock: their way is a way up or down over the ground whose route the room keeps clear (641, 6317,
  6389...); 7636 east and 7295 north stand some. Not changed (the route wins); the user may want flanks beside the route.
- tools/world_capture.gd `--view=name:room:side:DIRECTION`: the eyes from the room facing that side, a little down. Captures again,
  all at eye level, before = main f269c11bb, in storage/tmp/feat91-18/r2/ (before/, after/, pairs/): gate 4590 north, stile 5705
  east, cleft 7636 east, gateway 6818 east, fords 14407 and 8428 north, looserocks 15279 south, lichen 111364 north, the temple's way
  5705 north.

Package 18 ported onto main (2026-10-25, branch feat91/18-openings-port from origin/main ccc3d0350; the old branch
feat91/18-openings predates package 13 and was not merged, its diff redone): the openings are planned on the BorderSite path. The
main thread takes what an opening reads into the side's site (BarrierOpening.opening_site(): the kind, the road through it, the
run's tallest piece, the run's gap, and every mesh and kit size the plan may ask for, the made post and gate among them);
RoomBorders.plan_border() plans its pieces after the run's (BarrierOpening.plan_site(), reading the site alone, so on RoomPlans'
worker for a room built in steps as on the main thread), and lay_border() draws them with the run's (accent "opening_<kind>").
The run's gap is the site's (BorderSite.gap: ACCENT_GAP, or the opening's run_gap()). warm_sites() plans a cleft too. The rest as on
the old branch: the rule and the plans (barrier_opening.gd), the hidden rock screen and the lichen curtain (RoomDoors), accent_at()
/ border_place_of() / mountain_hills_of() for the census (tools/openings_census.gd), world_capture's `side` view, and the tests
(barrier_openings_smoke, borders_smoke's clear way, outdoor_doors_smoke, redhorn_pass_smoke).
Added with the port, the user at Path to the Old East Road (4590, "a wood-beamed archway in the hedge"), 2026-10-25: "In this exact
spot, the archway is very likely of green growth type". A rule by the side's kind: an archway the words stand as the way through
a side whose barrier is growth (BarrierOpening.GROWTH_ACCENTS: a hedge, a wood's edge, brush; RoomBorders.accent_at() of the side)
takes the look "growth" (MapProps; data/props/rules.json `archway`): a frame of timber, two posts and a beam, all but hidden in
low-poly leaf clumps in three hedge greens, climbing the posts and closing over the beam (ObjectBridges.build_growth_arch()),
the way under it 2.7 wide and 2.75 high. And an archway (any doorway the words stand on the side, RoomProps.DOORWAY_KINDS) is the
side's opening: kind "arch" (BarrierOpening.doorway_on(), asked of both rooms of the edge), nothing more built (no gate's posts beside it), the run closing in to it
as to a gate (census on main: 2 sides, the one edge 4590 north / 3425 south; the green look applies to any archway on a growth
side, whatever the side's opening). 4590 north stood the stone archway prop (main) and a gate's posts and leaf by the rule (old branch); now the green arch
alone.
Captures (desktop, off screen, Forward+): storage/tmp/feat91-18-port/before (main) and after, after2 (side views).

Package 14, Mountains by region (2026-10-25, branch feat91/14-mountain-regions, pushed, not landed; the form part needs a bake).
Schematic, generated only (no Meshy). Rows (data/overlays/regions.json `land`, a region's, or an area's over its region's where the
area is unlike it; OverlaySchema.valid_land()): `rock` (sRGB), `strata_dip` (1 as everywhere), `form` {ridge, spires, knolls: 0..2,
terrace: 0..1}, `evidence`. Proposed from the areas' own words (counts of the HILLS and MOUNTAINS rooms naming each word on adra.xml):
- misty_mountains: cool grey granite 5d6064, dip 0.6 (granite barely bedded), ridge 1.15, spires 1.2: the Misty Mountains' 448 rooms
  snow 52, peak 41, grey 13, white 11, ice 11, glacier 7, granite 5;
- the Redhorn Pass (area): red-brown 6a5651, ridge 1.25, spires 1.4: snow 24, jagged 16, red 7; Caradhras the Redhorn;
- the Blue Mountains (area): blue-grey 5a6068 by Ered Luin's name (few worded rooms);
- angmar (the Ettenmoors): dark slaty grey 57585a, dip 1.4, terrace 0.6: cliff 45, dark 40, grey 33, terrace 4, slate 3;
- mirkwood (Emyn-nu-Fuin): near-black mossy 4d5049, knolls 1.25: dark 82, black 51, moss 51, lichen 24;
- Southern Mirkwood (area): black basalt 46474a, spires 1.4: black 22, spire 5, basalt 4;
- Eregion (area): reddish layered 665b54, dip 1.5, terrace 0.5: red 13, reddish 8, layer 6, shale 4;
- dunland: warm grey granite 67635a, knolls 1.2; grey_havens (the Tower Hills): worn grey-brown 6a6760, ridge 0.7, terrace 0.35;
  the Lhun Valley (area): pale worn limestone 79766c; fangorn: yellow-grey limestone 726d62, terrace 0.5.
- No Ered Mithrin or Emyn Muil row: the map has no area of either.
One region lookup: bake/regions.py (region_of_areas(), land_of_area(), form_of_area()) is the bake's one place; face_kinds.py's
dry-region hills read it there (its own regions.json read is gone); the client reads the same file through MapOverlay (region_of(),
land_of(), the same area-over-region rule).
Client (no bake): WorldTerrain.region_rock_image(): RGBA8 one texel a cell, rgb the region's rock and a its dip over 2, carried from
each HILLS / MOUNTAINS room of the world over the land round it (a breadth-first walk from all rooms at once, nearest room wins,
REGION_REACH 6 cells, whole within 2), eased into the palette's rock; null where no region says. world_terrain.gdshader
region_rock() (Forward+ and Mobile; Compatibility is at its sampler limit and keeps the palette's rock) reads it with a noise
wobble of up to 11 units; mountain_rock(), face_rock() and mountain_surface's ms_rock_colour() take its rock (the paler heights in
the palette's proportion) and ms_strata() its dip. Cost: per rock pixel one noise and one texture read more; 3.3 MB on the GPU;
the image built at load in show_country() (a walk over the cells the hill and mountain rooms reach).
Form (bake, not run): mountain.py MountainField.build(forms=...): form_cells() lays each room's area's knobs over its rect, eased over
FORM_BLUR cells; ridge scales the big ridges, knolls the crags on the low rises, spires the pinnacles by the trails; terrace() steps
the mountainside over its valley floor (TERRACE_STEP 9 units, riser 0.35 of it, the line wandering 3 units with the crags) by the
knob times the mountain share. fine_stage.py passes form_of_area() of every room. Without forms the field is byte for byte as before.
Tests: tests/test_mountain_regions.py (regions.py's rule and the shipped rows, face_kinds reads it, terrace(), form_cells()),
tests/region_rock_smoke.gd (fast: valid_land(), land_of(), region_rock_image()).
Captures (off screen, shipped layers, main's land; before = origin/main ce2aef4e5): storage/tmp/feat91-14/{before,after}: misty-7774,
redhorn-15158, emyn-111370 (orbit and eyes). Seen: the Redhorn's rock red-brown, the Misty Mountains a shade cooler, Emyn-nu-Fuin
darker; the boulders and pillars (props) keep their own grey.
Open: the form part needs a bake (the coordinator's next trial); the props' rock does not take the region's colour yet.
Package 9, Clefts and cliffs on walked sides, checkpoint 1 (2026-10-25, branch feat91/9-clefts on feat91/10-19-rocks, pushed, not
landed; NO bake run yet: the land rules and their unit tests only, the coordinator's machine busy with a trial). Built on package 5's
walk_kind() (a step into a fall is no walk) and package 10's masses; nothing of 5/10/19/20 redone. ADVICE-GEOMETRY.md's G3:
- Clefts on a walked side (the 327; 319 on today's catalogue): tools/land_features.py offers the trench with `bridge`; tile_targets()
  weighs a bridged shape by bridge_fade (whole BRIDGE_SHOULDER 1.5 points off the walk's tube) instead of walk_fade, so the trench
  digs either side of the walk and the path crosses on a natural bridge (tube + shoulders, 3 points or more: the blade rule's least);
  fit_to_bake() keeps a bridged shape on a side another room walks (by design).
- Cliffs up on a walked side (the 139; 138) and a cleft's rim a walk crosses (10): a new shape `flank`, a ridge about the side's line
  (FLANK_HALF 4 units either side) at full height on both flanks of the walk, the walk passing between rock shoulders (the gate), the
  walk's tube kept by the same bridge_fade. Drops and ledges on walked sides stay as they were (an order, capped).
- Cleft rims beside a walk (the 709; 1,204 offered now, with the rims rule below): a rim of CUT_RIM_LEAST 6 or more, sure, way up is
  marked `cut_rim`; tools/word_cliffs.py strong() takes it (walked or not) and cuts it as a real face, its walks kept as solved (1,031
  marked: 916 cleft rims, 115 cliff rims; how many the cut keeps is the bake's report, word_cliffs.json).
- "Cleft here" with no rims named and no walked axis (the 595): closed_sides(), the room's sides with no exit at all, are the rims (two
  or more its walls, one a wall): 224 rooms walls, 192 a wall, 179 with no closed side (still a report line).
- Word cliffs skipped for "a room stands beyond" (the 351): with FIN_GAP 6 units or more between the foot line and that room's stand
  area, the wall is a FIN (word_cliffs.fin_lift()): held for the gap less FIN_KEEP 4, falling back toward the room at ROCK_FALL 2.0
  a unit (bake/mountain.py's), its top broken by mountain.py crags() (FIN_CRAG 1.5); the cone keeps the room's stand area, the step
  at the foot a cut as before. Nearer than FIN_GAP the side stays skipped (`fin_gap` in its row: the client's continuous wall, ROCKS
  option 2, is the candidate there).
Tests: tests/test_land_features.py (bridged trench and flanks in tile_targets, the walked cliff a flank, the walked cleft a bridged
trench, the closed sides as rims, cut_rim), tests/test_word_cliffs.py (a fin with room for it, a near room still cancels, fin_lift(),
strong() takes a cut rim). 110 related unit tests pass.
Checkpoint 2, the Redhorn ledge trail (the coordinator: rule first, else the hand). The rule tried (a census, not shipped): a walked
MOUNTAINS room with a drop side (the catalogue's drop or cliff down, sure, or a side fact down of 6 or more) and a deathtrap within two
cells beyond it. Map-wide it caught 6 sides in 5 rooms (sure; 7 with the doubted): 15268 east, 15274 east and south, Dunland's 60178
east, 60180 north, 60181 east; all but 15268 east are steps INTO the deathtrap, already package 5's lips. Narrow and right, but it
catches one side of the stretch the user means, so the stretch is the hand's: heights_hand.json HS.42, a new kind `ledge` (faces,
opens, face_by_at_least 12, drop_by_at_least 18, reach 40 units), each side chosen by the room's own words on its closed sides only:
faces 15162 n, 15163 n, 15166 n, 15167 n, 15248 e/w, 15267 n/w, 15268 w; open sides falling away 15164 s, 15166 s, 15262 n/e, 15263 s,
15268 e, 15275 e (the words quoted in the statement, with the user's "where are the rocks?? They are like knee high and then there is
none left and right of it" and "Redhorn death trap - isn't it a fall?"). tools/side_facts.py ledge_facts() makes them hand cliffs (up;
down with `held` = reach, at most LEDGE_HELD_MOST 64); tools/word_cliffs.py held_of() holds a fact's own `held` instead of the depth its
height gives, so the open side's fall holds 40 units out before easing back; the story solves no floor for a `ledge` but writes its
row into heights.json `statements` (bake/story.py story_ledge(): held where its hand cliffs are made, why "sides", their count), so
the editor's `mheight` says it held; verify.py's statement check leaves a ledge to the land. Numbered HS.42 (HS.39 MAPEDIT.77's,
HS.40/41 MAPEDIT.23's ridge on the trial branch). On the map: 9 faces and 7 open sides, none on a walk or a death step. The
deathtrap bottoms 15252, 15272, 15273 keep package 5's lips. Test: tests/test_ledge_trail.py. Seen only after a bake (not run).

### Package 12: water, marsh, mist (branch feat91/12-water-marsh-mist, 2026-10-25; on fix/lhun-river-sea merged with main)

Client, first checkpoint (no bake):
- Mist (ADVICE-DRAWING 2.7): MazeMist.place_crest(): a misty place's ridge stands taller the thicker its words make the mist,
  CREST 3.6 at no density, twice it (7.2, over a figure's head) at a thick place's 0.3 (readings_mist.json: 187 rooms at 0.3,
  90 at 0.15, which get 5.4); the maze's ridges keep CREST. Still two sheets, unshaded, no depth write, no FogVolume.
  tests/maze_mist_smoke.gd checks place_crest().
- Marsh (2.6): TerrainDressing.reed_beds(): a SHALLOW room of marsh (GroundEdges.marshiness() over 0.5) gets 2-4 reed beds about
  its border, 15-32 reeds each within 2.6 units, chest high (REED_BED_TALL 1.6), at most 120 a room, in the room's reed batch
  (one MultiMesh). The stream's single knee-high reeds and stones stay.
- Captures (off screen, Forward+, shipped layers): storage/tmp/feat91-12/{before,after}: mist-6497 (Entering a Misty Valley,
  orbit and eyes), marsh-11899 (Wet Path, orbit and eyes). Seen: the valley's mist walls stand higher; the wet path's marsh
  has reed clumps where it had a few knee-high stalks.

Banks (G8, 2.4/2.5): not drawn yet; one classifier only, the face families' cut bank (package 8, face_kinds.py). What the bake
must write for the client (for the coordinator's next trial):
- per river reach, its course's bend side at each bank point: water_bake's courses already hold the river line (plan(): the
  Hermite line through the rooms' middles); the signed curvature along it, sampled per land side against a room of water
  (outer bank: curvature against the bank; inner: toward it), into surface.json borders as `bank` {"side": n|e|s|w,
  "kind": "cut" | "bar" | "earth", "height": units over the water, "curvature": signed 1/units}.
- for "cut" (outer bend, closed side of a land room against water): a cut 1.5-3 units from the water's level to the bank floor
  in cuts.bin with the face family "cut bank" (face_kinds.py's family byte, as package 8 writes it), not a new classifier.
- for "bar" (inner bend): the water area's gentle 0.4 a unit (surface_features water_areas) kept, and a gravel class in
  paint.bin's B channel (or classes.bin) so the client paints gravel there.
- water rooms' closed sides (MapPresentation.closed_kind(): "rock" by water) then stop being boulders: earth by the cut bank,
  reeds on the bars and the marsh, rock only where rocky_bank() words say rock. That client change waits for the fields above,
  so a side does not lose its boulders before the land has its bank.

Banks, implemented (second checkpoint, not baked): the planes stage's channel (planes_faces.carve_and_fill(), the final land; the
water stage's own banks are redrawn there): bend_turns() gives each centreline segment its turn (the sine of the angle to the
segments meeting it), bend_sides() each bank point its side; outside a bend turning by BEND_LEAST 0.25 or more a cut bank (the bank
rising CUT_BANK_RISE 1.6 a unit over CUT_BANK_REACH 3 units: steep, so face_kinds (package 8) tags it the cut bank family beside running
water; no second classifier), inside a gravel bar (BAR_RISE 0.12 over BAR_REACH 8; points under BAR_OVER 0.9 over the water painted
stony in paint_classes.bin, BAR_STONY 220, growth 0). write_world() writes surface.json borders `banks` {land room: {side: cut|bar}}
(bank_records(): BANK_SIDE_LEAST 6 points of the side's strip). Client: WorldSurface.banks; MapPresentation.river_bank(); a side
that would be rock (boulders) and has a bank record (its room's or the room's across) is "none" (the land's face or shore), gated:
nothing changes without the record (every bake before this one). Tests: tests/test_river_banks.py (turns, sides, records),
tests/reed_beds_smoke.gd (fast: the reed beds, river_bank()). The reed beds stand in the quarters off the room's walkable cross
(TerrainDressing.fits()), each reed's footprint a stalk's. Needs the trial bake for the land and the records.

### Packages 9, 11, 12 baked (2026-10-26, branch land/trial-next-2026-10-26: the trial of 10-25 with main merged)

Released together (bake/release.sh, verify passed, found passes 1 and 2, side_kinds). What the merge and the bake needed:
- Package 12 x FIX.298: the trial's wandering sea edge (SEA_REACH_NOISE 12, SEA_WANDER 9) kept with main's apron (SEA_APRON =
  reach + noise + 6, 28 now); verify then found the sea floor's own low land 0.5-0.6 over the sea 23-27 units out (104356, 104361
  west): low land in a sea side's apron is laid under the sea (open_sides.SEA_LOW_LAND, water_bake).
- Package 9 (Redhorn ledge HS.42) x FIX.296's rim stones: a rim stone on 15164's south rim hung 0.93 over the ledge's drop; a rim's
  few stones are now asked over their whole footprint and corners (RoomBorders.over_an_edge()).
- FIX.294's walked shore x HS.43 (main): 16289 A Rocky Path, capped over Mirrormere and the Dimrill Stair's pool, dragged the
  Redhorn road (15275-15276 5.9); the shore cap now yields to the walk caps (room_planes.SHORE_WEIGHT_MOST). redhorn_pass and
  great_gates (the land north of the Threshold) green again.
- Open: cave_wall_foot_smoke (one cave piece of 116702 0.37 over Dim Cave 117184's floor, the ground by 116702's NE corner risen in
  this bake: the piece carved toward 116702 never reads the floor across; reach_to_ground() sampling past its box did not move it),
  under_bridge_smoke (down from the Nen-i-Sul deck the figure stops at the way's landing 5.5 units off 5375's middle on a dry bank
  0.37 over the river). Pictures: the trial's page (the landing report).

## Handoff / resume

Updated: 2026-10-23
Commit: docs only
Implemented: study and illustrations
Validation: none run (study)
Next action: the user picks the order in STUDY.md section 6
Blockers / unverified: captures of today not taken (NVIDIA driver mismatch, Radeon fallback hung); rerun listed in STUDY.md section 3
Proposed TODO / changelog text: FEAT.91 proposed: natural separators study; needs the order decided

The user on the green arch at 4590 (2026-10-25): "Will do for now, may be applied in other similar placed, but we need to remodel it later". Follow-up: a remodelled green arch (the look, not the rule).

## 2026-10-26: the user's look at package 15 (branch feat91/15-overhangs)

Pictures on main f8fd482e9 with the branch merged (arch ~/mume/storage/tmp/overhangs-1026/{before,after}/, before =
INDEMMA_FACE_SKINS=0; 261, 118776, 18485, 8517, 110681, three yaws each). The user: "I do not like this lower overhang, almost
next to the water. It is strange. And also there are floating stones." So: the undercuts (the brow over a hollow at a face's
foot) go; the lips on top are not judged yet. The floating stones are main's (in the pictures without the skins too): FIX.299.
Also seen: at 118776 a large flat green slab over the cliff and a brown wedge, from the land moved under the branch by the two
bakes since it was made: a defect of the branch to fix before landing. Test checkout on the desktop: ~/mume/indemma-overhangs.

Package 15 dropped (2026-10-26, the user). Two more rounds, neither landed: feat91/15-lips (the undercuts removed; the 118776 slab
was a lip hanging in the land's line-of-sight cut, not the land moved; the skins took the cut and faded near the eye; pictures
https://claude.ai/artifact/65xW3iLBwdhARhN6wUudi9) and on it feat91/15-walls (a graded face standing as a wall painted with the
land's own soft-face paint, a turf lip 0.8-2.2 over it; pictures https://claude.ai/artifact/Dg1i14pPHiyJ6gtS7Hi5Bh). The user on
the lips: "This is not something notable, impressing. Just small lips", and on the walls: "I still don't like it. The lip
specifically. Keep the variations of sand cliffs, if there are any and if it makes sense otherwise, drop the lip research."
Kept: nothing of the skins. The sand cliffs' variety is the land's own paint already on main (packages 6 and 8: sandstone ochre to
red by the variant, level strata with dark seams, hollows in the layers), untouched. The walls' sandstone ledges were the only
variation the skins added, and without a lip a wall needs the turf cap over the graded band (the part that read as a raised sheet
from above) while from the play camera it is the same paint on a steeper face: not worth it. A true vertical face stays package
7's cut along the side (a bake, the user's decision). The three branches stay pushed as the record (feat91/15-overhangs, -lips,
-walls); their captures are in storage/tmp/overhangs-1026, feat91-15-lips and feat91-15-walls on the desktop.

## 2026-10-26: packages 9, 11 and 12 released on the trial landing

Release 6 of land/trial-next-2026-10-26 (store 3adfa5d65f1c): verify all ok, map tier 140 of 142 (ways_ends as on main; redhorn_pass
fixed and green on rerun). Rim stones and FIX.299's faces now read one footprint (RoomBorders.footprint(): 8 ways at 0.5, 0.8, 1.0
and the box's corners); terrain stones settle on it too. River bank records skip cave and indoor walls (MapPresentation.walled_in()).
Pictures: the trial landing's page.

## 2026-11-03: rock faces from the rooms' words (FEAT.196)

The study FEAT.196 (storage/land-cover-study/STUDY.md on arch, section 1.3) counts the rock names and colours of the face
rooms and proposes face_kinds.py families 6 -> 11 (granite, dark rock, slate-shale, limestone, peat bank) plus a scree apron
and a colour tint.

## Map edits of this class (intake 2026-11-20, linked 2026-11-21)

MAPEDIT.1097: the green exit separator. Fixing the class should close them; check each room when this lands.

## The user's verdict (2026-12-12)

> "Done, i'd say"

Closed as done.
