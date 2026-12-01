# Natural separators: work packages (FEAT.91)

Merged 2026-10-23 by mume-00 from the two advisors' notes (ADVICE-GEOMETRY.md: the land and the bake; ADVICE-DRAWING.md:
drawing, materials, performance) on the facts (FACTS.md) and the earlier studies (STUDY.md, ROCKS.md, BANKS.md,
BARRIER-WORDS.md, PERF-CONTEXT.md). The user's words are in FEAT.91 "Decisions and evidence". Scheduled by the user:
"right after plains facelift". Sizes: S about a day, M two to four days, L a week or more (one worker).

Goals, in the user's words: "it must be clear, there is NO WAY in this direction, more natural feeling and more variety";
chasms "approached in the geometry"; rocks "bigger, bulky ... extend more into the exterior"; growth "XXX", not "| | |";
hills "more of a cliff"; mountains varied in colour and form; mechanics first, performance a cost per package.

## Order

| # | Package | From | Size | Kind | Needs |
|---|---|---|---|---|---|
| 1 | **Measure** | D1 | S | timing labels for borders, placement, kit loads; a `borders_off` row in frame_cost_probe; a baseline walk on the laptop | - |
| 2 | **Batch the side pieces** | D2 | M | placement as plain data, then one merged mesh per side (rocks, hedges, fences, walls) and MultiMesh for trees/reeds, shade by instance colour: 12-23 draw calls a side -> 1-3. Performance win alone; the merged side meshes are marked SightLand so OrbitRig.rock keeps the camera out of them (MAPEDIT.12, tests/camera_keep_out_smoke.gd) | 1 |
| 3 | **Kit preload** | D3 | S | barrier models loaded at map load on a thread, meshes prepared on a worker, materials in ShaderWarmup. Performance win alone | 1 |
| 4 | **Growth barriers (track A)** | D5 | M | layered scrub / crossing stems / trees, the lean rule (10-35 degrees, alternating, crossing at 0.4-0.7 height), thorns, roots, deadwood; the secret screen domed, less square. On 2's batching | 2; track A's branch |
| 5 | **Chasms from fall rooms** | G2 | S | one `fall_cell` rule (client and bake) and one `walk_kind` rule: a step into a fall room is not a walk; fall rooms become bake traps (`trap_features()`, surface_features.py:53); the chasm bed takes the floor below; pits leave it open. Fixes the Canyon Trail; accept at the Canyon Trail 6572-6577 (MAPEDIT.76); remove the hand statements HS.33-HS.36 if the rule makes them redundant or they conflict | bake batch 1 |
| 6 | **Face kind: earth or rock** | G1 + D7 | S-M | face_kinds.py decides rock / earth / sandstone / ice per cut by one rule (hard words, mountain country, word cliffs -> rock); written as cuts.bin's second byte (RG8), read in the shader's existing cuts read; a check that every cut has a kind | bake batch 1; perf/land-shader for the look |
| 7 | **Hills as earth cliffs** | G4 | M | the slope rule (`side_kinds_step()`, planes_region.py:562-614) gets a per-class face threshold (hills 1.5) at about 78 degrees; one-sided scarps instead of round ridges; a bench on earth faces of 8 units and more; scree aprons | 6; bake batch 2 |
| 8 | **Sandstone-earth faces** -> **face families** | D8 | M-L | strata, hollows, a wider grass lip in the face branch; trees and bushes along the faces (chunked MultiMesh), scree at the foot. Widened by the user (2026-10-25, two photos): families clay, sandstone, cut bank, chalk (and rock, ice) by water, drop, region and words, four seeded variants; dressing through BarrierBatch. First round on feat91/8-faces (FEAT.91) | 6, 7; perf/land-shader landed |
| 9 | **Clefts and cliffs on walked sides** | G3 | M | the 327 skipped clefts as a cut rim with a natural bridge for the path; walls beside the path for cliffs; the 709 strip-only rims as real cuts; a rims rule for the 595 "cleft here"; the 351 skipped word cliffs as rock fins; a trail cut on a ledge along a mountain side (Redhorn 15166 east to 15263/15267/15275): the land falls away on the open side for several cells, the cliff words (15162, 15163, 15262, 15267, 15275) become the face, and the deathtrap bottoms 15252, 15272, 15273 sit under it (MAPEDIT.8, MAPEDIT.11) | 5; bake batch 2 |
| 10 | **Rock barrier masses** | G5 + D6 | M + M-L | land: a barrier rule per closed hill/mountain side with nothing across, a bulky mass 8-24 units into the free land, fins with crags between two rooms; drawing: clusters of 3-5 overlapping rocks first, then generated rocks (12-24 cached variants) on the land's rock picture, so boulders and faces read as one rock; a closed side whose words name a boulder slope ("a steep slope covered by fallen boulders blocks your way south", 15161) is a slope of rock and stones, not a scattering; package 19 spares it (MAPEDIT.9) | 2, 6; bake batch 2 |
| 11 | **One barrier record per edge** | G6 + D10 | M + L | surface.json borders carry height, material, reach, a mesh-wall flag, a death-step flag per side; the client draws each edge ONCE in a chunked layer (like MapFiller) outside the room build, reaching into the free land; discovery and the window fade handled. Ends the double build of shared sides; the merged side meshes are marked SightLand so OrbitRig.rock keeps the camera out of them (MAPEDIT.12, tests/camera_keep_out_smoke.gd) | 2, 10 |
| 12 | **Water, marsh, mist** | G8 + D9 | S-M + S-M | river banks from the river's course (steep on the outside of bends, gravel inside); earth banks at water instead of rock; dense reed MultiMesh in marsh; taller mist sheets for mist words (no FogVolume: Mobile and Compatibility lack it) | 6 |
| 13 | **Placement off the main thread** | D4 | M | the barrier placement on WorkerThreadPool once the ground lookup is shown thread-safe. Performance win alone | 2 |
| 14 | **Mountains by region** | G7 + D11 | M + M | a `land` block per region (regions.json), regions.bin and a palette row in the shader (colour, strata dip; ochre and red rock possible), then form knobs and terraces per region in mountain.py | 6; bake batch 2 |
| 15 | **Face meshes near the camera** (optional) | G9 | L | undercuts, hollows, hanging roots: the height field cannot overhang, so a mesh near the camera, built off the main thread. After 8: along the soft faces' feet (undercut) and lips (overhang, root curtains) by heights.json `faces`, the family and variant choosing the profile | 8 |

| 16 | **Barrier words per side** | BARRIER-WORDS.md | M | parse each barrier sentence per side (the direction it names: "a wall of trees blocks your way north and east") into side -> barrier kind (growth, thorn, rock, cliff, water, marsh, fence, wall, mist), height/density words; a readings table the bake and the barrier record (11) read. A tool and data, no bake of its own; test sentence: 15161 "a steep slope covered by fallen boulders blocks your way south" reads as side south = rock slope (MAPEDIT.9) | - |
| 17 | **The default for undescribed sides** | STUDY.md | S-M | ~10,000 closed outdoor sides have no barrier words: a default per terrain and neighbour (forest edge, field hedge or bank, hill scarp, river bank), seeded variants; this is what players see most | 4, 16 |
| 18 | **Openings in barriers** | STUDY.md section 5, img/openings.svg | M | every exit through a barrier gets an opening of its kind: a gate in a hedge, a stile or gap in a stone wall, a cleft in rock, a ford in a stream; secret exits (1,057 outdoors) look like the barrier until found (a gap behind brambles, an overgrown arch); doors keep the one door API; loose-rock and lichen-curtain doors (15279 south, 111364 north) draw no door piece, frame or loose block: a dark gap behind the rocks or the curtain; report how many hidden natural doors the map holds before changing the rule map-wide (MAPEDIT.11, MAPEDIT.80) | 4, 11 |
| 19 | **Fewer loose boulders** | ROCKS.md | S | the crag trios of stretched pieces on ~3,850 hill and mountain rooms: fewer, larger, grouped, never in a row | 10 |
| 20 | **Deathtraps as falls** | the user, ADVICE-GEOMETRY.md | S-M | the user: "also add deathtraps. they usually are also falls." Deathtraps (rule: not drawn, entrances marked) and fall rooms share ONE fall rule (5's `fall_cell`, next to `deathtrap()` in space_rules_map.gd:304): the lip cut and the bed below come from `trap_features()` (surface_features.py:53-91, bed 9-14 units, DROP_DEPTH surface_recipe.py:43) for both; depth by the scale class (FEAT.104: a land chasm by storeys, an underground "great" fall without a bottom in view, fog); the lip reads as an edge (broken ground, loose stones, a rim), never a barrier across it (the way exists: it is a fall); deathtraps that are not falls (water, fire, other words) sorted by their description words first, with counts | 5 |

## Acceptance for every package
- **The height rule** (FEAT.104 WP-S1): nothing that closes a way is lower than about 4.5 units (2.5 figures), or else it
  is land (a cut of at least one storey, water, a mass). A rule test on the barrier record, not on map state.
- No row of single pieces on a cell line; no gap over 0.8 except at an exit; every exit keeps its opening.
- One barrier per shared edge (no fence on both sides of a room).

## Bake batches (one release each)
- **Batch 1** (5, 6): small height change; trial bake, verify, the map tier once at hand-over.
- **Batch 2** (7, 9, 10, 14's form part): heights change; trial bake, verify, the map tier once at hand-over, compared with
  main; captures of the canyon, a sloppy hill, a boulder side, a mountain range. (The geometry advice says "full suite";
  the rule since 2026-10-22 is the map tier for a bake-only change, plus the tests of any client file touched.)

## Performance on the laptop (PERF-CONTEXT.md)
Wins on their own: 2, 3, 13, 11 (draw calls per side 12-23 -> 1-3; kit loads off the main thread; placement off the main
thread; each shared side built once instead of twice). Costs: 4 and 10 add pieces (only on 2's batching); 8 and 14 add
face work in the land shader (only after perf/land-shader, in the face branch and the existing texel reads, compile-time
variants). Measure with 1's labels: frame_cost_probe A/B pairs and long_frames_probe walks.

## Pictures
Today: img/sep-cap-*.jpg (the eight places), img/facts-*.jpg (canyon from above and at eye level, a cut the bake did make,
a sloppy hill, boulders, a fence, a water edge, a marsh, mountains), img/banks-*.jpg (grey walls by soft words).
Proposals: img/approach-*.svg and img/openings.svg.

## Open questions for the user
- Which canyon near the Warrens: the Canyon Trail in the Trollshaws (6572-6577, most likely) or the ravine south of
  the Warrens (6051-6063)?
