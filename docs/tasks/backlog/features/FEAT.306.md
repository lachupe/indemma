---
id: "FEAT.306"
kind: "feature"
status: "done"
priority: "P1"
area: "feature"
renamed_from: []
owner: "unassigned"
closed: "2026-11-27"
---

# FEAT.306 — One placer for everything that stands in a room: areas in a room, ranks and the dial from one place

Type: epic in steps (design step first; each later step small, with pictures)
Area: rooms/placement
Depends on: FEAT.294, FEAT.295, FEAT.303 (on main); runs beside FEAT.296 and FEAT.298, which must already point this way
Related: FEAT.297 (buildings; postponed by the user, to be planned with the special objects and building models)

## Goal and scope

The user, 2026-11-17, after asking whether "area objects" exist ("this part of the room is a forest: draw 1 tree at this
distance, 3 trees at that one, X trees at max zoom"), whether ground cover does it the same way ("more heaps, more apple
trees etc.") and whether there is placement in the room ("forest patches along the road"): told that all pieces share one
dial but three placers put them down by separate rules, "I'd like the work to go in that direction already".

Today (main 158a64759):
- One dial for all pieces (`dial_scale()`, `DistanceDial`, `data/render/distance_dial.json`).
- Three placers with their own rules: a room's trees, undergrowth and stones (`TerrainDressing`, `ForestStand`, `RoomArea`);
  the trees between rooms (`FillerRanks`, `MapFiller`); ground cover (`cover_plan.gd`, `cover_clutter.gd`, SurroundCover,
  PlaceCover). Side pieces and props are further placers.
- The only defined region inside a room is the active area (`ActiveArea`, FEAT.303): where things must not stand. Forest,
  field and thicket are room-wide kinds. Nothing is placed by where it is in the room (along a road, at an edge, against a
  cliff, by water).
- What falls between: orchard trees, stooks and haycocks, tree patches versus cover patches that do not know of each other.

The direction: one description of what stands where in a room, and one way from it to ranked, dial-driven pieces.
1. **Areas in a room.** A room has a short list of areas: a kind (forest, orchard, thicket, field of a crop, meadow, scree,
   reeds ...) and a place (the whole room; along a road; along a side; a corner; by water; against a cliff; a patch).
   The bake decides them from the room's words, its terrain, its neighbours and its region; a hand can state them in the
   overlay. The active area and the ways stay clear in all of them. Today's rooms become "one area, the whole room", so
   nothing changes until an area says otherwise.
   The user, 2026-11-17: "After all this are different rooms usually - forest and plains. Plains may have an effect on
   forests room, on the sides." So the room stays the usual area: a room is a forest or a plain as a whole, and areas
   inside a room are the rare case. The common case to build first is the **neighbour's effect at a side**: where a forest
   room meets a plain, the forest thins toward that side and a few trees and bushes may stand over the line on the plain's
   edge; likewise a field against a wood, reeds toward water. This is a rule from the two rooms' kinds and the side between
   them (open or closed), not a hand-drawn patch.
   The user, same day: "But this also naturally means, less forest, less trees on the sides and a bit of grass." So the
   effect is on both layers together: toward the plain's side the trees thin out AND the ground under them turns from
   forest floor to the neighbour's grass, with grass tufts in place of undergrowth. Trees, cover pieces and the ground
   skin must read the same falloff, or the grass and the gap in the trees will not line up.
2. **One placer.** Given an area, its kind's density row and the room's clear places, one piece of code lays every possible
   piece once, ranked, for trees, undergrowth, stones, cover pieces, heaps and crop pieces alike. The three placers become
   callers of it, then are deleted (no two systems side by side).
3. **One row per kind.** Density (count near, count far, spacing), sizes and dial class of every kind in data, beside
   `forest_density.json` and `distance_dial.json`; no placer keeps its own numbers.

Not in this ticket: buildings and special objects (FEAT.297 and the special objects track), the ground's texture (it is
paint, follows the camera, class FIXED), sides (FEAT.296; they are LINE pieces and stay where the bake put them).

### Amount is per installation, from the words (the user, 2026-11-17)

"There should be different 'max' settings for each single installation. If prop states that the ground is 'littered' or uses
similar words to describe that there are literally loads and loads of pieces all over the place, then when zooming in the
amount should go up, way more up compared to our current few items. Normal pieces, where the amount is specified, should be
in general capped by this amount (one boat, two lamps) and not so easilly disappear. Chances are - they are important props."

So a kind's data row is only the default. Each installation (one reading's thing in one room) carries an **amount** the
bake takes from the words, and the placer and the dial obey it:

| Amount | Words | Near | Far | Size far |
|---|---|---|---|---|
| counted (n) | "a boat", "two lamps", a number | exactly n | exactly n, never multiplied, never dropped by a budget or reach before the room itself goes | holds more size than scattered pieces (as an important prop; at least the POINT curve, to be tuned) |
| few | "a few", "some", no amount word | today's few | a gentle rise (about 2x) | the kind's row |
| many | "scattered", "strewn", "dotted with" | clearly more than today | the kind's full rise | the kind's row |
| littered | "littered", "covered in", "heaps of", "everywhere", "piles of" | loads, all over the room outside the clear places, far above today's few items | the kind's full rise on top | the kind's row |

- The numbers per amount and kind are data rows; the word lists live with the bake's reading rules, not in the game.
- Today scattered pieces are one curve for all (size 0.6 far, count x1; FEAT.294). That is wrong both ways by this rule: a
  littered floor shows a few items, and a counted prop shrinks like litter.
- Where the amount is today (from the land cover track, 2026-11-17): two paths that do not join.
  - Props: the props reread gives a count `n` (0 for a mass or no number) and an `amount` one|few|many|covers ("many" = 5+,
    littered, strewn, heaps; "covers" = floor covered or buried). `tools/props_amounts.py` / `props_bake.py` write it to the
    props layer and the game reads it in `src/runtime/rooms/prop_amounts.gd`: one = 1, few = 2-4, many = 5-12 per cell,
    covers = many x1.5, each capped by the kind's `scatter_max` in `data/props/rules.json`; copies that find no slot
    (`PropSlots`) are silently left out. That cap is why a littered floor looks like "a few", and the silent drop is why a
    counted prop can be missing.
  - The land reading (lc-3) has the text's own amount words on props (littered, strewn, piles, heaps, several ...);
    `tools/land_fields.py` keeps the quantity words; nothing in the game reads them yet.
  - Ground cover: none|few|patches|whole through the cover plan; stumps and fallen trees counted 1/3/6 per cell.
- To do for this rule: "littered" becomes its own amount above many/covers, not capped by `scatter_max`; a counted prop's
  number is exact and protected (a missing slot is an error to fix in placement, not a silent drop); one amount scale shared
  by props and cover.

## Steps

| # | Step | Notes |
|---|---|---|
| 0 | Read the three placers and write the shared interface: what an "area" record holds, what the placer takes and returns, where ranks and classes are assigned. Output: a design note in `docs/tasks/distance-dial/`, no code | Fable or Opus; with Land and skins as second reader |
| 1 | The shared rank-and-pose helper: one function used by `TerrainDressing` and `FillerRanks`, pictures unchanged | deletes the duplicate |
| 2 | Ground cover pieces call the same helper (FEAT.298's rank half is to be built so this is a move, not a rewrite) | Land and skins |
| 2b | Amount per installation from the words (counted / few / many / littered) carried from the bake to the placer; counted props hold their number and more size | the user, 2026-11-17; done 2026-11-20 (props and cover on one scale; the cover's own pieces keep their littered/few as before) |
| 3 | Kinds as data rows: orchard, stooks and haycocks, crop pieces get rows; each stands on the dial | answers "more heaps, more apple trees"; done 2026-11-20 (the cover's kinds; TerrainDressing's own draw joins with step 4) |
| 4 | The area record in the bake and overlay, every room "whole room" at first; the game reads it | bake change: one package |
| 5 | The neighbour's effect at a side: density of a kind falls or spills over toward a side by the neighbour's kind (forest/plain first) | the user's first case; pictures at the Bree woods' edge and Lórien's edge; step A (forest/open) and the pairs (road, brush, water; a field toward water) built 2026-11-21 |
| 6 | Other places inside a room (along a road, by water, a patch), from words; only where a room asks for it | later, rare |

## Rules for work started before this ticket (binding from 2026-11-17)

- FEAT.298's rank half: place cover pieces through a function that takes (area rectangle or mask, clear places from
  `RoomArea`, a density row, a seed) and returns ranked poses, not through code woven into the cover chunk builder; numbers in
  data rows; `dial_scale()` by include, no copy.
- FEAT.296 and FEAT.299: nothing to change; they place nothing.
- Any new kind of standing piece gets a data row and a dial class, never its own distance rule.

## Acceptance

- Every piece that stands in a room outdoors (not a side piece, not a building or special object) is laid by the one placer
  from an area and a data row; the old placers are gone.
- A room can hold more than one area, and a piece of one area never stands in another, on the active area or on a way.
- With every room as "whole room", pictures at the test places match those before the change.
- Orchards, stooks and haycocks, crop pieces, tufts and clumps all change with the dial by their own rows.

## Validation

Rule tests only: pieces stay inside their area and off the clear places; ranks are stable for a seed; the far count never
shows fewer pieces than the near one; no source outside the placer assigns a dial class to a standing piece (a check that
forbids the old way). Pictures per step at 117098, 118097, 117742, 21587, 3185 and one Shire field room.

## Decisions and evidence

- 2026-11-17, the user: buildings "separately and with a lot of care and testing", combined "with the special objects and
  models used for buildings". FEAT.297 is not started from the distance-dial track.
- 2026-11-17, the user, on areas in a room: first "current solution will do for now", then, on hearing the placers are
  separate, "I'd like the work to go in that direction already". So: direction binding now, steps as capacity allows.
- 2026-11-17, from the land cover track (FEAT.290 on main): the ground already has one falloff to reuse. The bake gives every
  cell a regional ground (a vote of rooms within 3 cells), blended smoothly with no room edge; a room's own ground is a
  noise-edged blob round its centre that falls into the regional mix toward every side alike. `cover_plan.gd` `read()` gives the
  weights of the kinds at any point. Step 5 plan: trees thin by reading that same weight; a side-specific pull (the plain's
  side only) is added once, in the bake's region vote, and ground, cover and trees all follow it.
- Orchard apple trees are cover models today (cover_clutter, a 4-unit grid along the rows); they take rank and size in
  FEAT.298 and may move to the one placer with an orchard row.
- FEAT.298's rank half is built as one function (area, clear places, density row, seed) -> ranked poses (agreed by that track).
- 2026-11-19, step A (the neighbour's effect at a side), decided by the worker, coordinator to confirm:
  - Rule: a FOREST room meeting a FIELD or HILLS room through an exit between two neighbouring cells, with no sharp face between them,
    is a soft side (bake/cover_stage.py soft_edges(), rule 3c). Closed sides, roads, water, brush: unchanged (reeds toward water and a
    road's verge left for later). From kinds and sides only, no room ids. About 1,400 soft sides in 1,010 wood cells.
  - Carrier: the bake writes the soft sides (4 bits, W N E S) on the wood's cell of cover.bin, in the base texel's row-step bits, which
    only a planted field uses (cover_codecs EDGE_*, pack_edges()).
  - ONE falloff, three readers: the land shader's cover_edge_pull() (cover_ground.gdshaderinc), its port SideFalloff.pull()
    (src/runtime/world/side_falloff.gd), read by CoverPlan.read() (the near pieces) and TerrainDressing (the room's trees and undergrowth).
    The pull is 1 on the side's line, 0 by EDGE_IN = 0.34 room into the wood (band width noise-varied by 35 %) and by EDGE_OUT = 0.12 room
    into the open ground. Ground: the mix gives way to the open cell's own ground by the pull (grass drawn as grass). Pieces: a wood's
    trees, undergrowth, stumps and logs stand by 1 - 0.9 pull (a hash per point, so the dial's far ranks follow), grass tufts drawn in
    the band by the pull; the open room stands 0-2 trees and 1-2 bushes a side within 3.2 units of the line (TerrainDressing.spill()).
  - SideFalloff is the seed of the one placer (step 2): its keep() is an area mask (PiecePlacer.Area.mask).
- 2026-11-20, step B (steps 1 + 2), decided by worker, coordinator to confirm:
  - One rank-and-class path: PiecePlacer (src/runtime/rooms/piece_placer.gd) now holds class_of() (moved from DialRanks),
    tree_custom() (the forest band's trees and the hung crowns), customs_of() (a room's batch), footprint(), Crowd (moved from
    DialRanks) and extra_ranks() / wood_ranks(): the one loop of extra ranks (count from count_far and most_extra by tier, evenly
    rising starts, tries darts a slot, spacing at the peak footprint). DialRanks.extras() and FillerRanks.extras() only supply the
    darts and the keep-outs (a callable each); their own loops, DialRanks.class_of/custom_of/footprint/Crowd/PIECES/TRIES and
    FillerRanks.TRIES are deleted. Ground cover already placed through place().
  - The room's own pieces (ForestStand.plant(), TerrainDressing's draws) and the band's own trees (ForestBand.cell_pieces()) keep their
    own draw for now: moving them onto place() changes every picture and needs the area record (step 4); the simplest step consistent
    with "pictures unchanged". So ranks and classes are one path; own-piece layout joins place() with step 4.
  - Numbers out of placers into data: distance_dial.json `ranks` (tries 6, size_jitter [0.85, 1.1]) and `counted_kinds` (stump, log,
    log_small); forest_density.json `reach` 7.4 and `draws` 14 (ForestStand). Per-kind rows of TerrainDressing's own counts are step 3.
  - Rule tests: tests/test_dial_class_forbid.py (no source in src/ outside piece_placer.gd names a standing class, builds dial custom
    data, reads count_far/most_extra/peak for ranks, or keeps its own Crowd; distance_dial.gd and side_dial.gd exempt: the dial itself
    and the LINE sides, FEAT.296), tests/piece_placer_smoke.gd (ranks stable for a seed, far count never below near, a budget never
    raises the ranks, class rules).

- 2026-11-20, step 3 (kinds as data rows), decided by the worker, coordinator to confirm:
  - One row per kind of the ground cover: data/render/piece_kinds.json `cover.kinds` (every cover piece: look, heights, sizes, its dial
    class, and a field piece's step, every-n-th ridge, jitter, yaw, seed salt, tier and fallow thinning, `mixes`), `cover.fields` (which
    pieces a crop stands, growing or cut; `other` for any crop not named), `fallow` 0.45 and `counted_spacing` 3.0; read through
    PiecePlacer.layer() / kinds() / kind_row() (JsonFile.fixed: once a process, any thread). CoverPlan.plan_field() is one loop over a
    crop's rows (an orchard's grid is its row's `layout`); a haycock is a stook row's mix (a fifth, its own height), of the stooks' class.
  - Deleted: CoverPlan.PIECES and STALK_STEP, STUBBLE_STEP, STOOK_STEP, STOOK_ROWS, BED_GAP (unused), BED_ROWS, VINE_ROWS, VINE_STEP,
    VINE_LEAF_STEP, ORCHARD_JITTER, the fallow 0.45, the inline jitters (0.6, 0.5), steps (0.5, 0.45), the bed and vine `length` and the
    vegetable bed's class written at its call; tests/test_dial_class_forbid.py now also forbids a `"class": cover_...` or
    `PiecePlacer.RANK`-like class in src/ code and a PIECES / STALK_ / STOOK_ / BED_ / VINE_ / ORCHARD_ ... constant in cover_plan.gd or
    cover_clutter.gd, and checks every row's class.
  - Numbers moved, not retuned; every kind already stood on the dial: orchard trees cover_rank (count_far 3: a grid twice as fine each
    way far off, "more apple trees"), stooks and haycocks cover_flat ("more heaps", 1.5: every other slot of a row far off), vine rows
    cover_height, vegetable beds cover_size, crop stalks, stubble, leaves cover_rank, tufts cover_rank, the near grass cover_grass. No
    class changed; the orchard keeps its own seed (0) so its trees stand as before.
  - Left: the ground tables (TUFTS, GRASS, GRASS_DENSITY, TALL_DENSITY, ROAD_STONE_DENSITY: densities by the ground's kind, not a
    kind's row) and TerrainDressing's / ForestStand's own draw (its terrain profiles), which move with the own pieces onto place() (step 4).

- 2026-11-20, step 2b (amounts per installation), decided by worker, 2026-11-20:
  - One amount scale: data/render/piece_kinds.json `amounts` (classes counted, few, patches, whole, many, littered: near/far for the
    placer, least/turn/per_cell/most/capped for a prop's pieces, ground [count, size] for PlaceCover; `words` the props layer's words,
    `ground_words` readings_ground's thin/patches/deep). Read only through PiecePlacer: amount(kind, n), amount_row(), of_words(word, n),
    pieces(amount, cap, cells, seed), of_ground(word). The cover's `amounts` left distance_dial.json (same numbers); PlaceCover's own
    AMOUNTS table moved onto the scale (same numbers). tests/test_dial_class_forbid.py test_one_amount_scale forbids a second table.
  - Deleted: PropAmounts.AMOUNTS, MANY_LEAST, MANY_MOST, MANY_PER_CELL, SCALE_MOST, COVERS_FACTOR and count() (the second table);
    CoverPlan.amount_of() (callers use PiecePlacer.amount()); PlaceCover.AMOUNTS; the `capped` note on an item.
  - Counted: a stated number (n of 2 or more) is counted whatever the word ("twelve bones", amount many: exactly 12); no word is counted
    one. Exact, never capped by scatter_max (before: "two troughs" stood one, a trough has none). A counted copy is no spare: it takes the
    crowded-out search as an item does, then, failing its kind's places, any free place on the floor outside the clear places
    (PropAmounts.room_for()); still none is reported unplaced with "a counted piece found no place (a placement error)". A small prop whose
    words state its count is drawn as far as its room (PropDetail.keep(), not the small clutter's 70 m fade); the small pieces of a
    larger prop (books on a shelf) still thin. Props are not on the dial (no multimesh), so "never multiplied" holds as it is.
  - Littered is its own amount above many: the bake writes `littered` (tools/props_amounts.py amount_word()) for the reread's `covers`
    and for a `many` whose own words say littered, covered with/in/by, heaps, piles of, everywhere, countless ... (data/props/amount_words.json,
    an input of the props layer; scattered, strewn, dotted stay many). The props layer was baked again in the branch (tools/props_bake.sh,
    30 s; only amounts changed: 748 covers and 515 many became littered). Pieces: 24 + 4 a turn (+16 a cell past the first), not capped by
    scatter_max, strewn by PiecePlacer.place() over the whole room outside its active area and ways, under the trees' crowns (a crown wider than
    PropSlots.CROWN keeps only its trunk), each copy 0.55-0.85 of the kind's size (loads of bits, not loads of whole heaps). A kind on a wall, on water or with
    a length stands a many scatter for littered. Many: 6/9/12 (+3 a cell), still capped by scatter_max ("clearly more": was 5/7/9). Few
    unchanged. The layer still accepts an older layer's `covers` (as littered).
  - Not done here: the ticket table's far-off sizes for props (props are not on the dial at all; the cover's counted pieces already
    hold class counted); few's "gentle 2x rise far" for the cover (few stays size-only, the cover pictures unchanged).

- 2026-11-21, step 5's pairs (the neighbour's effect at a side by the neighbour's kind), decided by the worker, coordinator to confirm:
  - ONE rule extended (rule 3c, bake/cover_stage.py soft_edges()): EDGE_PAIRS (the soft room's terrain -> the kinds it thins toward)
    and EDGE_ACROSS (the across room's terrain -> its edge kind): FOREST toward open (FIELD, HILLS), road (ROAD), brush (BRUSH) and water
    (WATER, SHALLOW, RAPIDS); FIELD toward water. Never a planted field's own side, never across a sharp face (a face between a room and
    a water room is sharp too: the water rooms' own sharp set). From kinds and sides only, no room ids.
  - Carrier: the across cell's EDGE KIND, two bits of its base texel's G (cover_codecs EDGE_KIND_SHIFT 6, pack_edge_kind(); a planted
    field reads open). One falloff still, its numbers by kind in one table (cover_codecs _EDGE_ROWS -> edge_rows() -> the shader's EDGE
    row, CoverCodecs.EDGE_TABLE): band depth into the soft cell, thin of trees, thin of undergrowth, ground (the across region, or its own:
    a verge's grass, a bank's marsh grass and mud 0.6), accent (bushes 0.18 on a verge, 0.55 at brush, reeds 0.75 on a bank).
      open 0.34 / 0.9 / 0.9; road 0.24 / 0.95 / 0.6 (trees step back, a few bushes stay); brush 0.3 / 0.65 / 0.2 (a softer, bushier edge);
      water 0.22 / 0.85 / 0.85.
  - Readers: cover_edge_pull() / SideFalloff.pull() / CoverPlan.read() / SideDressing (keeps() by kind, tree or undergrowth; edge_band():
    tufts toward open and a verge, the brush's bushes, reeds 1.6 tall on a bank, 120 draws by share).
  - A bank follows the shore, not the cover's meander: the wander reaches 6 units, more than a bank's band, and carried the reeds into
    the water (16566: the band covered 0 % of the room) or the room's middle (3094). A water side's depth is measured at the point
    unwandered (pull()'s `ru`; the shader's r_u), and the water cell itself takes no band. Land-land pairs keep the meander.
  - Census (the preview land bake): 3,538 soft sides in 2,446 cells: FOREST-open 1,410, FOREST-road 245, FOREST-brush 134, FOREST-water
    515, FIELD-water 1,234.

## Handoff / resume

Updated: 2026-11-21
Branch: feat/306-step5-pairs (step 5: the pairs)
Commit: "FEAT.306 step 5 pairs: a wood thins toward a road, water and brush, a field toward water (one rule, edge kinds in cover.bin)"
  and its follow-ups (a bank's reeds chest high, 120 draws; a bank follows the shore, not the meander)
Implemented: rule 3c's pairs (EDGE_PAIRS, EDGE_ACROSS), the edge kind in cover.bin, the EDGE table (shader, SideFalloff, CoverPlan,
  SideDressing), the bank measured unwandered
Validation: side_falloff smoke (254 checks: per kind band, ground, accent, keep; a verge both sides of a road; a bank at the shore whatever
  the wander), test_cover_stage, test_shader_tables, shader_compile smoke; preview land bake + --verify on the same output;
  storage/feat306s5/ (play, eyes0, eyes180): 1580 Dense Grove (road S): the wood's south half a grassy verge, trees stepped back;
  2682 (road E, S): light forest opening to grass toward the road; 6170 Young Forest (brush N): thinner toward the brush, bushes and dry
  grass; 16566 At the Bank of the Celebrant (water W, S): a marsh-grass strip and reeds along the shore (12 band reeds, 0 before the
  shore rule); 3094 At the Bank of the Brandywine (field, water N): the room's core stands 2.5 units back from the shore, so its own band
  is a sliver (5 %) and the bank's reeds there are the cover's few; 117098 unchanged.
Next action: the user's look (tools/accept.py: 1580, 6170, 16566, 3094); then step 4 (the area record)
Blockers / unverified: taste: how thick a bank's reeds (a field whose core stands back from the shore shows few); the kit's reed reads as
  dark blades at eye level
