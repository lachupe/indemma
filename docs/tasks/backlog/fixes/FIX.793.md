---
id: "FIX.793"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "71de9c00796a 2026-12-18"
requests: ["2e3a7c805e1a6f95ff0fca86c96a06fe", "54dfc7fff1e4ae72e65c42f198a7f8de", "e15803eac2c2ab63cc319f4c1816ffed", "9e406d9044df48739ef3f5965cf7a3de", "cfa23f1ed536e42c301cefbefeacdf40", "51087d2a39f3b01a9a19a9dd5d57f515", "cfb5f365e6d2bc422a07ea31ba706045", "6df15fc75811adb6f3284ff911a10c16", "b37e93378c46673ab796f44b93bf4900", "fec4fb2dcd695288ff52be43ff48639c"]
implementers: ["1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a", "House kit"]
user_word: {"quote": "Close it then", "day": "2026-12-29", "source": "chat with the session Ten map edits 1227, after it reported FIX.793 mostly fixed (17 doubled positions in 6 places, no dungeon pieces) and proposed closing it with the rest in one small ticket", "recorded_by": "7c9c9544-631c-59f0-8b4a-404938212f80"}
closed: "2026-12-29"
---

# FIX.793 — One course per closed stretch, one material resolver (double walls, dungeon kit, bare remainders; root cause 2026-12-02)
- kind: fix
- priority: P1 (proposal). The class reaches 773 edges with two keys on one line, 215 edges with doubled whole-wall models, 4,563 edges wearing the
  fallback dungeon kit, 84 sides with a bare remainder, and three tickets the user failed twice.
- size: L (5 slices, each lands alone through a package bake; S1 and S2 are small and can land first)
- evidence and running notes: `<storage>/rootcause-2026-12-02/findings/walls.md` (measured on the release world of 2026-12-02, main 2ee3a12a3,
  read only; nothing was run in Godot, so the pictures' pieces are matched to records, not re-seen)

## Problem

A closed side is laid by whoever holds its EDGE KEY, and several layers can each hold a key, or part of one, on the same line. Nothing owns a
STRETCH of a line. So one stretch gets two courses, four, or none.

1. **Two faces always** (`bake/side_kits.py modules()`, the loop `for k, face in enumerate(("a", "b"))`, with `table()` giving every file depth
   `FACE_DEPTH` 0.5). Right for a panel carved on one face. A kit whose wall is a whole model is laid twice back to back, each mirrored at random:
   `mannish_ruined.files.wall = Ruin_Wall_Mannish_Run` (`tools/found_gd/rooms/wall_kit_rule.gd:254`). An Old Barn 15929 west: 4 positions, two ruin
   runs at each. Map-wide 728 positions, 215 edges, 80 rooms (also `Ruin_Wall_Numenorean_Run`).
2. **Two keys on one line** (twins, a house's rooms under one model, abutting miniatures, a room drawn inside another's rectangle). Each key gets
   its own pair. 1,234 positions carry kit walls of two or three keys (773 edges): `18761:north|` + `18762:north|`, `18106:east|` + `18107:east|`
   (Rushey's River Inn), `110974:north|110975:south` + `110976:north|` + `110999:south|`. Positions with 4, 6, 8, 10, 12 kit walls: 1,714, 122, 32, 10, 2.
3. **A hold with no taker.** The header of side_pieces.bin has ten "not me" lists (`held` with reasons miniature 311, mouth 148, bridge 124,
   fall_air 96, twin 66, gem 31, drop 30, model 16; `city` 104; `interface` 86; `land` 78; `over_ways` 86; `twin_ways` 10; `inside_only` 957).
   None names who lays the stretch instead. Hobbiton 2463 east and 2433 south, Rushey 3176 south and 81 more sides have a bare remainder
   (cities-uncovered-side-remainders.md, bm-rests-land-pass.md); `side_frames.rests()` takes any edge on the line for a wall, also one that
   lays nothing (fable-decision-one-course-per-stretch.md); a side across a frame border knows no room across (cities-cross-frame-neighbours.md).
   Castle Yard 5047 north is `interface`: nothing there.
4. **A way's opening is not a stretch either.** A secret door's kit wall is laid whole by the bake (`side_frame.runs_whole()`) and the runtime
   hangs its own leaf on it; opening moves the leaf and the whole wall stays (116335 north, "pillars"). A way of another storey is listed over a
   wall (`over_ways`, 6169 north) and its own drawer still draws a doorway there.
5. **A face with no kit takes the dungeon kit** (`side_kits.py file_of()`, last line `PACKS[family]`). Fornost's inn 3926: `3887:north|3926:south`
   and `3926:east|102616:west` are all `dungeonkit/template-wall`, the dark slabs with pillars of the user's picture. 29,608 such pieces on 4,563
   edges; 3,728 on the open world, 1,160 in Fornost, 556 in Tharbad, 242 in Bree, 228 on Hobbiton Hill.
6. **A built place's room under the sky is closed by growth.** `side_kits.decide()` gives no kit to an INDOORS room under the open sky and FIX.530's
   town wall reaches CITY rooms only, so Castle Yard 5047 west is 29 thicket pieces and its east a drystone field wall.
7. **Five material paths** draw a wall-like surface, each fixed alone: wall-kit GLB pictures, `WallPieces` looks with `Palette` detail, the cave
   shell's stone arrays, `WayMaterial`, and the fallback pack. `assets/wallkits/hewn/wall_Image_0.jpg` is near one colour (grey stdev 7.6 of 255);
   the "hewn stone" fix a35b7c2d0 changed the cave shell's rock, which does not draw 116335.

## Why it was possible

- The unit of ownership is the edge key. A key is one room's side (or a pair's shared part), not a place on a line; two rooms on one rectangle
  have two keys for the same metres, and a long side met by a shorter neighbour has no key for the rest.
- Every exception was added as a stand-down ("held", "city", "interface", "over") in the layer that found it. A stand-down is a promise that
  another layer lays the stretch; no code checks the promise.
- `tests/side_one_drawer_smoke.gd` counts drawer KINDS on a side (SideDraw, the room's nodes, the edge layer). Two courses that are both
  SideDraw's count as one drawer. `tools/place_walls_census.py` asks "does some piece close the side", so a double wall passes and a wall on
  the wrong owner passes.
- The kit table says nothing about a file's shape (panel or whole wall), and `file_of()` has a silent default.
- "Which wall" is asked of the room's MMapper terrain (CITY, INDOORS, under the sky), not of the place the room belongs to.

## Why it was hard to fix

- Each fix patched the layer where the symptom showed: FIX.417 (rests in frames), FIX.530 (a town closes its own sides), FIX.532 (a wall under
  another room's way), FIX.616 (buildings), MAPEDIT.774/779 (outer face kit, one branch in `record()`), MAPEDIT.985 (tiers), FIX.663 (rests on the
  land pass: closed two sides, added a T0 failure, raised overlap_sides 9 to 14, parked). The next layer still laid its own.
- MAPEDIT.1247 (6169): failed verification twice on 11-28 (first "unchanged", then "W/E/S walls now stand, north keeps a doorless gap"), was sent to
  "cities" on 11-30, and was swept to `shots` on 12-01 by the commit that recorded its failure. The fault is two storeys of one house on one line;
  the wall rules that were patched are not where it is.
- MAPEDIT.1256 (116335): the fix went to the cave shell; the room is drawn by the hewn kit. MAPEDIT.1317 (3926) was never worked: staged by a name match.
- MAPEDIT.1138 (112026): closed with a hand "cliff" side line; the land made a strip on the line with nothing behind it ("paper thin").
- The checks pass on the wrong thing (above), so every one of these landed green.

## Solution

One contract: **every closed stretch of every side has exactly one course; a way's opening has none; a hold is a hand-over with a named taker.**
(Fable's decision of 2026-12-02 for Hobbiton, made general.)

1. **S1, kit file shape (small, first).** `WallKitRule` / the edge bake's `kit_table` states per file `shape: panel | whole`. `side_kits.modules()`
   lays one piece a slot for a `whole` file (full depth, no second face, no random mirror of a second copy); `table()` takes its depth from the
   shape. The DESOLATION runs and the palisade run are `whole`. Delete nothing else yet. Test T1.
2. **S2, one kit resolver, no fallback pack (small to medium).** New `bake/side_kit_of.py kit_of(world, room, side)`: the face's own kit or look;
   else the kit of the face across; else its place's (the frame's or town's culture kit, the same source `Settlements`/`KitFace` use); else the
   building model's kit. `record()` and `file_of()` call it; the `PACKS[family]` default in `file_of()` and the `outside_kit`/`across` special case in
   `record()` are deleted; a worked face with no answer stops the bake with the edge named. The dungeon kit stays only where a place states it.
   Test T2.
3. **S3, the stretch table (the core, large).** New `bake/side_stretches.py`, run once after the edge table and before any side layer:
   - input: the edge table, `frames`, `world`, `models`, the realised rects, the map's grid neighbours (so a side across a frame border knows the
     room across: FIX.790's direction, from MMapper's cells, not the drawn layout);
   - output per (frame, storey, line): disjoint stretches `[lo, hi]`, each with `owner` (one edge key, or `model:<room>`, `shell:<frame>`,
     `ring:<town>`, `land`, `bridge`, `mouth`) and `state` (`closed`, `way:<key>`, `open`), written into side_pieces.bin's header as `stretches`;
   - rules, in order: a way's opening is `way` for its own key and for every other key on that line and storey; back to back, the room across owns
     a stretch where it lays its own course; where it lays nothing (open lone face, held side, drawn way without a course) the closed room owns
     its whole stretch; an uncovered remainder is its room's own (a one-face closed stretch: Cities' design); twins and rooms under one model share
     ONE owner (the lower room id, or the model for the outside); a stretch under a building or town model's footprint is the model's outside and
     the room's kit inside; a cave shell's rooms' stretches are the shell's.
   - `side_frames.rests()`, the land pass's hold (`side_pieces.py` l.775-837, `side_miniature.HELD`), `side_kits.lay()`'s `over`/`twin` handling,
     `side_small`'s twin hold, `side_city.interface_keys()` and `city_ring` ask `stretches.owner()` and lay only what they own. The header lists
     `held`, `city`, `interface`, `land`, `over_ways`, `twin_ways`, `inside_only` are then written FROM the table (same names, for the client),
     and the code that decided them in each layer is deleted.
   - the client: `SidePieces.drawer_of()` and the six stand-down predicates read the one table; a closed stretch with no pieces and no named
     taker is a bake failure, not a client fallback.
   Tests T3, T4.
4. **S4, ways and built places (medium).** (a) A way's stretch is owned by its door: the bake lays no wall piece in a secret's opening; the
   door's leaf is the closed state (the kit's whole-wall leaf), so open means open. Agree the leaf with the doors ticket (class B); this ticket
   only removes the wall under it. (b) A closed stretch of a room that belongs to a built place (a frame or town with a culture kit: a castle, a
   ruin, a fort) takes that place's wall through S2's resolver, also under the open sky; growth and field walls are for rooms of the open land.
   (c) `interface` no longer means "nothing": the table names the taker or it is a failure.
5. **S5, one surface resolver for wall-like surfaces (medium).** `MaterialRule.surface_of(place, room, what)` returns the stone/timber/earth set
   (albedo, grain, normal) used by wall kits' recolour, `WallPieces` looks, the cave shell's stone and `WayMaterial`. The hewn kit takes the
   shell's hewn stone (Rock050) instead of its flat picture; earth and timber looks take real pictures at a stated texel density; no drawer has a
   plain-colour default. A place of few rooms takes one stone (majority of its rooms' words), a room's own words add an overlay (rime, soot), not
   another rock. Tests T5.

Deleted when done: `PACKS[family]` default; `record()`'s outside special case; per-layer hold logic named in S3; `tests/place_walls_ratchet.json`'s
`twin` buckets (they become 0 by rule).

## Contract tests

- **T1 no doubled whole wall.** In side_pieces.bin: no two closing pieces of one frame and storey whose footprints overlap by more than a third,
  unless both are `panel` files of one edge facing opposite ways. (Today: fails on 728 positions.)
- **T2 no fallback kit.** No `kit_wall` piece whose kit is not the answer of `kit_of()` for its face; no `dungeonkit/*` in a place that states
  another kit. A forbid-the-old-way check: `PACKS[` is not read in `file_of()`.
- **T3 exactly one course a stretch.** For every (frame, storey, line) the table's stretches are disjoint and cover every room side on it; every
  `closed` stretch has closing pieces of exactly one owner along its whole length (widest gap under the T0 limit) or a named non-piece owner
  (model, shell, land, bridge) that exists there; no closing piece stands in a `way` stretch. (Today: 1,234 multi-key positions, 84 remainders.)
- **T4 a hold names its taker.** Every key in `held`/`interface`/`city`/`land` maps to stretches whose owner is another existing drawer. Replaces
  the kind count in `tests/side_one_drawer_smoke.gd` (a) with pieces' owners.
- **T5 no plain surface.** Every material a wall-like drawer returns comes from `surface_of()` and has an albedo picture whose grey stdev is over
  a floor (the flat hewn picture fails today); a forbid check that no wall or way builder makes `StandardMaterial3D.new()` with a bare colour.
- All are rules any correct map satisfies; none records today's counts. `tools/place_walls_census.py` gains `--stretches` and prints the
  before/after list of every changed side for the landing.

## Verification on the user's rooms

After each slice's package bake, the records first (the scratch census in walls.md), then off-screen pictures of the WHOLE room, one capture at a time:
- S1: 15929 An Old Barn: one ruin wall a side. 4725 Fallen Inn north.
- S2: 3926 The Crown of Arnor Inn and its neighbours 3887, 3921, 102616: Numenorean on both faces, no dark slab. 12338, 6169 outer faces.
- S3: Hobbiton 2463 east, 2433 south, 2422 west; Rushey 3176 south and 18106/18107; 18761/18762; the 84 remainders' list; Fornost 3933 (REQ-03).
  No census class rises, no new T0 failure.
- S4: 116335 north: search, open, walk through; nothing stands in the way. 5047 Castle Yard: west and east in the castle's wall, north closed round
  the gate. 6169 north: whole wall, no doorway of the storey above.
- S5: 116335 hewn walls show stone grain; 12338 earth walls not blocky; 14961 one stone with rime; 4725's stair in stone.
- The user's look is owed on S1, S2 and S4 (first visible changes).

## The user on houses, miniatures and instance icons (2026-12-02)

> The was a ticket, wither pulled or not - about new houses being small and actually placed correctly, but the issue being
> that the houses do not control their surrounding exits. There is a cottage, or new small house and a miniature. When you
> enter it, the walls are drawn. When you leave, the hosluse appears. Neat mechanic. But the house as the map states, should
> block S, E exits, for example. And right now there is just the house standing in the open. Exits are fully free. Thisbis
> bothering me as a new gap in design

So: a side the map closes (no exit) beside a house, a miniature or an instance icon is closed in the world; where the model
does not span it, the room owns the rest of the stretch and closes it (a fence, hedge or wall by the place). MAPEDIT.1322-1327.

## Covers

| Item | Room | What | Slice |
|---|---|---|---|
| REQ-05 | 3978 | an iron gate with a plain fence beside it: the side course at a gate | added 2026-12-02 |
| MAPEDIT.1322 | 116659 | no exit north, the side stands open | T4 + remainder |
| MAPEDIT.1323 | 10236 | a door alone in the field, no fence beside it (held miniature) | T4 + remainder |
| MAPEDIT.1324 | 13420 | no walls left and right of the cave entrance (held miniature) | T4 + remainder |
| MAPEDIT.1325 | 13143 | an instance icon must close N and S | T4 + remainder |
| MAPEDIT.1326 | 112685 | small houses leave N and W open | T4 + remainder |
| MAPEDIT.1327 | 112717 | houses do not close the sides with no exit | T4 + remainder |
| REQ-09 | 15929 An Old Barn | double walls in the miniature | S1 (+S2 outer face, S3 model shell) |
| MAPEDIT.1317 | 3926 The Crown of Arnor Inn | dungeon walls inside the city | S2 |
| REQ-67 | 116335 An Old Grave Chamber | quadruple walls, the opened exit still shut | S3, S4a (leaf with class B) |
| MAPEDIT.1256 | 116335 | hewn stone one flat colour | S5 |
| MAPEDIT.1247 | 6169 A Storage Cellar | walls, the doorless gap north, rooms seen up and north | S3, S4 (storeys with class D) |
| REQ-40 | 5047 Castle Yard | bushes and field wall in a castle, the open north | S4b, S4c |
| REQ-42 | 5049 Before the Castle Gate | the old wall beside the castle model | S3 (model owns its footprint); cause not settled, see walls.md F7 |
| REQ-68 | 118892 Troll Home | columns inside the rock walls | S3 (props ask the stretch owner; the shell's surface) |
| REQ-47 | 12338 Dwellings in a Hidden Village | pixelated wall texture | S5 (+S2 outer face) |
| REQ-18 | 14961 Rimy Cave | one cave in two materials | S5 |
| REQ-46 | 4725 Fallen Inn | plain grey staircase | S5 (the stair itself with class D) |
| MAPEDIT.1318 | (see record) | "the wall to the north ... consists of two walls" | S3 (by title; check the room) |
| FIX.663 | Hobbiton 2463, 2433 | rests on the land pass (parked branch fix/land-rests-663) | S3 replaces it |
| FIX.790 / REQ-03 | Fornost 3933 | a side across a frame border knows no room across | S3 input |
| FIX.530 (open part) | Rushey 3176 south | a town street's uncovered remainder | S3 |
| MAPEDIT.1319 | a-stone-farmhouse/a-wooden-barn, the two large tents | overlapping miniatures (census counts rects, not cells) | S3 census; the two true overlaps stay map edits |
| MAPEDIT.1150, 900, 972, 974, 840, 1242, 323 | (see records) | "no walls" in a cellar, a room, a miniature; "only an arch" | S3 by title: check each against the stretch table before assigning |
| MAPEDIT.1217 | (see record) | "one column here has no proper texture" | S5 by title |
| 2e3a7c805e1a6f95ff0fca86c96a06fe | 3926 | The Crown of Arnor Inn: "the double walls are still present" (picture keep/finds/request-pictures/2e3a7c805e1a6f95ff0fca86c96a06fe.webp) | S3 one course per stretch |

The last three rows were found by title in the open backlog and not traced; the coordinator should confirm each on the table's output.

## Not this class

- MAPEDIT.1138 (112026) and REQ-53 (112027), Bottom of a Chasm: the "paper thin" wall is land, a hand cliff line (`mapedit1137-1138-chasm-walls`,
  sides_hand.json) raised as a strip with nothing behind it. The user's ask (raise the neighbours, a connector space, lower walls) is the heights
  class (G). This ticket only adds the check that a cliff course has ground behind it.
- REQ-35 (8537) A Creaking Bridge: both sides are held `bridge` and no wall piece is wrong; the gorge's cliffs and the deck's seating are
  terrain and bridges (A/G/D).
- REQ-43 (5049): the castle model's floor colour against the land: models and materials of the model (F), not a wall.
- REQ-40's wish for Numenorean ruin walls in particular is a new request for the castle's kit; S4b gives the place's wall, the kit choice is data.
- The door half of REQ-67 (what the leaf of the "pillars" secret is and how it opens) belongs to exits and doors (B).
- The storey half of MAPEDIT.1247 (a cellar standing at storey 0 under its house) belongs to up/down ways and storeys (D).

## Reports of 2026-12-16 and the next step

The user, 2026-12-16: "The double walls and bree houses upper parts seem to be the biggest issue." New reports: MAPEDIT.1453 (Old
Courtyard 5584): "Wtf is with this bree addition to the walls everywhere now? This does not work!" (a Bree half-timbered upper house
drawn over a ruin's wall); MAPEDIT.1383 broken again 12-16 ("Still the same"); 8 reports since 12-08 on 4 rooms (<storage>/
ticket-analysis-1216/clusters.md class A). A named second wall layer still in the game: TownFacades draws its own course at the side's
normal * (half + 0.30) whatever the side's owner (town_facades.gd; <storage>/ticket-analysis-1216/bree-poc.md section 3), and the bake's
T10 check counts only the bake's pieces, so the user sees doubles the check passes.
Next: a cause pass on the user's eight rooms (which drawer lays each of the two courses), then one owner per stretch for the game's
layers too (TownFacades, RoomWindows, house model shells), with a test that forbids a second course.

## TownFacades removed (2026-12-16, branch fix/793-no-facade-layer-1216, ADR 0402)

The user on MAPEDIT.1453 (5584): "Wtf is with this bree addition to the walls everywhere now? This does not work!" TownFacades laid a
second course (plinth, plaster, timber, gable, slate, chimney) on 420 sides of 269 rooms map-wide by runtime word tests, never by the
side's owner (cause study <storage>/ticket-analysis-1216/double-walls-causes.md). Deleted with its upper and gable windows in RoomWindows
and its facts row; RoomWindows keeps its ground-floor windows. The Bree upper storey comes back as FEAT.633's finish of the owning wall.
The cause study's other causes stay here: C2 every side between two rooms laid twice, one piece per room (198 lines mix kits or
looks; 3919, 6859, 118156|118157, 110566); C3 a house walled twice, model shell and kit walls (ecac7dcfcd's shared-wall grouping; the
Pony, FIX.1172); C4 probable cave shell plus kit wall (6859). Next slice: plan() gives a stretch one owner with an outer and inner
finish, side_kits.modules() stops laying the other face's piece, side_pieces.verify() becomes one slot one piece over the world.

## Handoff / resume

Updated: 2026-12-18 CET (Unfinished topics, handed over)
Commit: S5a landed on main 71de9c0079 (fix/793-s5-c4-1217), in release bake bake1218b (b8e0ca24d7); earlier slices in the sections below
Implemented: S5a, hewn rooms drawn once in Rock050 (see the slice notes below)
Validation: the landing gate; the bake
Next action: pictures of 116335 and 6859 (hewn rooms now in Rock050) to confirm one wall each; then the next slice listed below
Blockers / unverified: the pictures; the analyst's title-only backlog additions still unchecked

Slice S4a (Cities, 2026-12-03, fix/walls-s4-793): one course a stretch. bake/side_stretches.py owners() names one owner for every stretch
two keys' courses stand on (twins on one rectangle, lone faces back to back, a room drawn inside another's rectangle, a frame's rest), run once
after every layer laid; the other keys' pieces there are taken off, a key left with none is held `stretch` (proven by covered(): the other
keys cover its line as much as it did); keys not drawn together (one room over the other, another storey of one miniature, a building's
inside not shown to the other) keep their own. Owner order: a kit wall, a room drawn smaller (the building owns its stretch), the denser
course, a two-face edge, the lower key. T10 (side_pieces.verify()) fails a stretch laid twice on the drawn pieces. Fact side.stretch_owner.
Side trial on the S3 edges: T0-T10 0, frames 0; height-aware census of positions with two keys' pieces 1412 -> 1095 (the rest: a room's
own corners, the inside walls of a building's storeys drawn one at a time). Not yet: the per-layer stand-downs of S3 (held, city, interface,
land) as views of the table; kit-wall-vs-course choice data.

PARTLY (Fable's review, 2026-12-03): S4a removes the second course after laying (side_stretches.owned(), run last), it does not prevent it:
a layer that lays after it, or a piece role outside its lists, brings the double wall back, and the rank is a second place deciding who
closes a side. Next slice (Cities, after doors lands): owners() asked BEFORE laying, each layer laying only the stretches it owns; owned()
stays as the assert. Until then the forbid in words: nothing appends to `pieces` after the owned() call.

Slice (A) round 5 (Cities worker, 2026-12-03): candidates, then owners, built. side_pieces.prepare() / candidates() (pure, key-seeded, writes
nothing; a test lays every key twice) / commit(); side_stretches.plan() on the candidates' cover (bare()), a miniature or instance behind
first (behind_instance()), the ring where it is a line's closure next; side_stretches.islands() the one reading of where a key lays for the
plan and for T10 (reach() deleted); city_ring.plan_ring() before any key, tower_spans() (a gate tower's footprint as spans laid round),
place_rings() on the candidates; clear_towers(), the gate's enclosure drop and the unrested pass after laying deleted (facts
side.stretch_owner forbids them). A key left with nothing of its own is held `stretch` when covered() proves it (others' islands, the ways,
its own closed spans); a way laying nothing is held `open` (WAY). Trial 16 (side stage on FIX.833's edges): T0 land 0, T10 0, holds
unproven 0; frames T0 1: 1618 W / 1619 E (FIX.843's hand line mapedit1119-havens-rocky-crag: its family alone, Fable's call C, and nothing of
it fits; no other key on its line). Miniature/instance rank: 80 stretches change owner. Views: <storage>/cities-icons/f799a-views/views.txt.

Slice S3-rest (worker, 2026-12-04, fix/stretch-table-793): T3 measured by rule, the doubles left removed at their source, T2 checked.
- T3 census: tools/place_walls_census.py --stretches (two_key_census()): every position where two keys' closing pieces stand (one frame and
  storey, heights meeting, centres within half the narrower footprint), classed by the bake's own rules, not a list: pseudo (a key with no
  face), inside_apart (a building's inside not shown to the other), own_corner (one room's two sides), corner (two lines across), end_meet
  (two stretches meeting, side_stretches.LEAST), apart (two map storeys, two decks, drawn_together() false, storeys shown one at a time),
  one_floor (apart, but both courses on one floor), double (one line, drawn together: T3's 0). On a copy of the world, side stage only:
  before 9,431 positions, double 31 (107784/107787 26, 107789/107803 3, Bree 117700/120171 2), one_floor 56; after: double 0, one_floor 56.
- Causes removed: drawn_together() called two edges stacked by the direction of their first faces alone, so two half-cell rooms side by side
  (107784/107787, both on their cell's forest line) were "one over the other", floors 0.48 apart, and both laid; now two of their rooms'
  drawn rectangles must overlap. line_of() kept a line's fixed coordinate to the thousandth, so a third-cell row's foot (-104.999) and a
  whole cell's top (-105) were two lines; now to the hundredth.
- Twin holds: one rule, side_stretches.twin_holds() (TWIN where the twin lays, HELD where another key's course does); side_small.twins_held()
  and held_twins() are its two halves until side_pieces.run() and side_frames.lay_storey() call it once (side_pieces/side_frames: other worker).
- T2 does not hold yet: dungeonkit pieces 177 -> 161, 116 of them in places stating dungeon (troll caves, Dol Guldur). Removed: 16 kit walls of
  rock-cut kits (cut_rock, dwarven_cut, orcish: base natural) on sides laid worked (own_module() now takes the kit's base piece, the cave kit's).
  Left: 42 kit doors `dungeonkit/gate` from the EDGE table's doorway (KitFace.doorway(), tools/found_gd/edges/kit_face.gd) on kits that have a gate
  (1020|1021 dwarven_ruined); 3 kit_plain boxes from side_frames.plank_pieces() (`sk.PACKS.get(family, sk.PACKS["worked"])`).
- Not done (S3's header lists as views of plan()): every decider left is called from side_pieces.prepare()/run() or side_frames.lay_storey():
  `miniature` (prepare(): seated = side_miniature.held_keys(), held whole before candidates), `interface`/`city` (prepare(): side_city
  interface_keys()/own_keys(); lay_storey(): drop_keys() and the `beside` additions), `land` (run()'s inline set), over_ways/twin_ways
  (side_kits.lay()'s layout facts, gathered by candidates()/commit()), twin holds (two calls). Each becomes a view when prepare() hands those
  keys to plan() as candidates with their drawer as the first-rank owner (behind_instance() for the miniature's own sides, the ring/city for
  interface and city) and the header writes held reasons from plan()'s owners.
- one_floor (56, a finding): two rooms on one rectangle a storey apart in ONE deck (side_frames decks split at a wall's height; storey_apart()
  at 2.0) lay both courses on the lower floor: Grey Havens 101441 over 101440, Bree 120174/120177, Antti's cottage 113280/113281, 118069 over
  118054 (the world's storey 1 pass). drawn_together() keeps them apart by the coordinator's rule; whether the upper course stands at its
  floor or one owner lays the line is a design call (a precise "stacked" rule made 101441's west wall stand over 101440's door: reverted).
- Measured: T0-T10 0, frames failures 0, holds unproven 4 before and after. NEEDS BAKE for the census on shipped data.

Slice r6 (worker, 2026-12-04, wide6/cities): one call, one floor rule, no default pack.
- Twin holds called once: side_pieces.run() and side_frames.lay_storey() call side_stretches.twin_holds() once each (held and ceded passed in);
  side_small.twins_held() and side_stretches.held_twins() deleted; fact side.stretch_owner forbids both names.
- One floor (the Coordinator's decision under the standing rule "two storeys keep their own walls", recorded in Decisions): a course's floor is
  its deck's (coarse_bodies.decks_of() -> side_frames.flat_ground(): in one deck the lower floor wins under an overlap, so the upper room's
  walls were laid and seated on the lower floor). decks_of() now puts a room drawn on another's rectangle a wall's height OF THE LOWER ROOM'S
  SCALE over it (DECK_APART x scale) on a deck of its own; in an upper deck's pass flat_ground() holds its rooms' floor DECK_PAST (4 units,
  past side_kits.FLOOR_IN) round them, so their walls stand and are seated (side_kits.seat()) on their own floor and are never drawn down
  over the storey under them, whose own walls (the lower deck's pass) close that face. Grey Havens 101441 (2.3 over 101440, scale 0.5): its
  four walls at 2.3 (were 0: its west wall over 101440's door, whose arch reaches 2.2); Bree 120176/120177 at 3.6-4.3 (were 1.6-2.0),
  Antti's 113281 at 1.13-1.44 (was 0.5), camp 117951, Angmar 102815/102844/102847 at 4.6 (their second tier from 0 doubled the lower
  storey's walls), and on the land the stacked miniatures 7807-7812, 117592, 113256 lay their own walls (held twin 23 -> 12). Moria's
  full-scale rooms 2.3 apart stay one deck (a half storey, under a wall).
  Census (w6d world copy, side stage, before = this branch at 61b40098a): one_floor 56 -> 9, double 0 -> 0; T0-T10 0, frames failures 0,
  holds unproven 4 -> 4, leaf ways unseated 0 -> 0. Left: 118069 (world storey 1, drawn at 6.93) over 118054 (storey 0 at 6.88), 9
  positions: one floor in the data, no storey between them (heights, not the deck). Tests: test_side_frames KitWalls (a half-scale room
  2.3 up, its shared side with a lower room; rooms side by side or a half storey apart at full scale share a deck).
- T2, plank_pieces(): the plain wall round a plank door takes its face's kit through the one resolver (side_kits.record() + file_of(), as
  parapet() does); the `sk.PACKS.get(family, sk.PACKS["worked"])` default is gone, a worked face with no kit, no look and no stated dungeon
  stops the bake (NoKit) with its edge named. The Farm House's foyer 117467 east: dungeonkit/template-wall:box -> wallkits/mannish/wall:box.
  dungeonkit pieces 161 -> 158 (kit_plain 3 -> 0). Left for T2: 46 kit doors dungeonkit/gate (the EDGE table's doorway, KitFace.doorway()
  in kit_face.gd: another worker's) and 112 kit walls in places stating dungeon.
- Not done (item 4, S3's header lists as views of plan()): not started in r6. Found while reading: plan() owns by the candidates' cover
  (bare(): a key owns nothing where its stones stand nothing), and the drawers of these lists lay no stone in this pass (a miniature's own
  sides in its frame, the city's walls, the land's relief), so fed as candidates they would own nothing and the other keys would keep the
  line. The view needs plan() to take a drawer from outside the pass: {key: drawer} for the stretches it closes (the miniature's frame
  pieces' spans, the city's ring and recipe spans, the land's closing spans), ranked first, and the header's held reasons written from
  plan()'s owner of each key; then prepare()'s `seated`/`city`/`interface` skips, run()'s inline `land` set and side_frames' drop_keys()
  /`beside` additions go.
  Measured for it (w6d, after r6): of the header's held keys, 15 `miniature` and 10 `model` keys share their line with a key this pass lays
  (105495 south with 105510/105511 north, 105885 east/south, 112956 east with 113193 west; 6563 north/east/south with 6561/6562,
  101674|101675 with 101676 north): where the drawer outside the pass draws the line too, a double the census (one frame at a time) cannot
  see. Under the owner rule the miniature or instance owns those stretches: these are the first lines the plan() view changes.

Slice T2-doorway (worker, 2026-12-04, fix/stretch-table-793): no fallback kit in a kit way's doorway.
- Source: two copies of "the kit's piece, else the family's pack": KitFace.doorway() took the SIDE kit's piece only (WallKitRule.side_kit()
  is alphabetical: a mannish hall cut into cut_rock rock got cut_rock, base natural, so the worked side stood dungeonkit/gate); and
  bake/side_kits.py doorless() read its kit table, which is empty when side_compose plans (only side_pieces.run() and side_frames.lay_all()
  call sk.use()), so every open way through stone got "%s/gate" % PACKS[family] (1020|1021 dwarven_ruined, 117320 mannish) and S4b B11b's
  kit arch never fired in the world's plan.
- One resolver: KitFace.way_piece(record, family, piece): the side kit, then each face's own kit, of the side's family with the piece (a rock
  mouth: the kit's gate where it has no rock mouth); else a face's look's doorway ("look/<look>/gate", door_mesh() draws it as before); else
  the cave kit's where the side or a face is rock or wears a rock kit; the dungeon kit's only where a face states walls "dungeon"; else none
  (a bare gap). KitFace.doorway() asks it for every piece and decides the doorless arches itself (B11b, the stone-closure arch; a live
  doorway prop keeps its gap); writes the side's `arch`. doorless() is its reader: own = the doorway's `arch` where it is a wall kit's, the
  stone branch only with an arch; its gate_rock branch and the PACKS fallback are gone.
- Walls: file_of()/own_module() keep the same pack rule for walls in Python (cave kit for rock, dungeon only stated, else NoKit): one rule,
  read at lay time from the kit table; not merged here.
- Tests: tests/edge_kinds_smoke.gd kit_doorways() (every kit with a gate x every rock kit across x cave/building x door/open/mouth: never
  the dungeon gate; stated dungeon, look and mouth cases); tests/test_side_kit_t2.py forbid of a pack-made way file in bake/ and src/
  (ratchet 0) and doorless() never names a pack; tests/test_side_kits.py's doorless tests give the edge's `arch`.
- Measured: edge bake + side stage on a world copy (storage scratch w6c/mine, this branch merged with wide6/cities) against S3's after3:
  dungeonkit pieces in side_pieces.bin 161 -> 114; outside places stating dungeon 61 -> 0 (kit_door dungeonkit/gate 46 -> 0, kit_plain 3 -> 0,
  kit_wall 12 -> 0: the 14 left all stand on faces of 118959, 119150 and 16165, which state walls "dungeon"). Edge doorways with a
  dungeonkit file: 248 -> 1 (118959:east|119150:west, stated). T0-T10 0, failures 0, holds unproven 1 (knob). edge_kinds_smoke 753 checks ok. Left (plank_pieces()' 3 kit_plain: slice r6):
  side_compose never calls sk.use() (record() l.299 `ruined in TABLE` is empty in the plan too); void_way() gives a void way's
  doorway no `arch` (it stays a gap); the game's own kit doorways (map_room_view.gd, cave_kit.gd mouth_piece()) for kit_client sides.

Slice r7 (worker, 2026-12-05, wide7/cities-stretch): drawers outside the pass own their stretch in plan().
- r6's finding re-measured (tools/place_walls_census.py --stretches, new held_shared()/shared_holds(): keys held for a drawer outside the
  pass whose stretch another key's closing pieces stand on, drawn together): not doubles. All 29 `miniature` cases were the in-place
  miniature's OWN sides laying its land side's line (105495 S held for the miniature, 105510/105511 north its own rooms: the hold's taker in
  the pass; two pass keys on one line are two_key_census()'s). All 11 `model` cases were two decks apart (6563 deck 2 over 6561 deck 1,
  96013 over 15690, 101674|101675 vs 101676): two storeys keep their own walls. With the bake's drawn_together(): 0.
- The source all the same: held keys never entered plan(), so nothing made the owner rule hold for them. side_stretches.plan() takes
  `outside` (side_pieces.OUTSIDE_HELD: a way-in or building model, an instance's icon, a gem; and the city's own lines, CITY_DRAWN /
  CITY_LINES, closed/void/opening, never a drawn portal into a space): they own their whole stretch before any key of the pass;
  outside_of() names the drawer. owners_before() feeds them; a key that ceded its whole line to one is held with the drawer's reason (or
  listed in the header's `city`), result `handed` {key: drawer}, proven by the drawer's row (unproven_holds()); spans an outside drawer
  owns leave the pass's T0 unclosed(); a way keeps its own opening's stretch (its frame, its leaf's seat: FIX.907; first trial put
  113317 north's leaf seat unlaid, T8 1, fixed).
- Measured (side stage on a world copy, storage scratch w7b, before = b77202eee): two-key census unchanged (9013 positions, double 0,
  one_floor 9); held_shared 0 -> 0 (land frame); 5 kit sides now handed to the city's own lines (113253 E, 119394 W, 119462 N, 119463 W,
  119755 S: kit_wall 19626 -> 19621, unchecked by eye); T0-T10 0, failures 0, holds unproven 4 -> 4, leaf seats unseated 0 -> 0.
- Tests: tests/test_side_stretches.py Outside (made rooms: an outside drawer owns before a kit wall, only its own stretch, rooms apart keep
  theirs, shared_holds() finds a course on an outside drawer's stretch and hands a miniature's land side to the pass).
- Not done: the remaining deciders as views (prepare()'s `seated`/`interface`/`city` skips, run()'s inline `land` set, side_frames'
  drop_keys()/`beside`, side_kits.lay()'s over/twin ways); held_shared reads the land frame only (frames' stones are in their own rooms).

Slice w7a (Cities worker, 2026-12-05, wide7/cities-ways): KitFace.way_piece() the only chooser of a way's doorway/mouth file.
- The game's own kit doorways (kit_client sides): MapRoomView.build_cave_boundary()'s arch/mouth, open_arch_kit() and WayOpenings.doorway_piece()/
  plan() read way_piece() on the side's annotated edge record (KitFace.side_record(): the EdgeWays record, annotate()d as the edge bake does)
  through CaveKit.way_source() (answer -> mesh() args; none -> a bare gap, never the family's pack). The mouth rule is KitFace.mouth_piece()
  (doorway() and CaveKit.segments() ask it); CaveKit.mouth_piece() is gone.
- A void way's doorway: KitFace.annotate() decides it (a void face with an exit, KitFace.void_way(), as an opening: its arch way_piece()'s);
  bake/side_compose.py void_way() makes none up.
- The kit table: bake/coarse_bodies.py read_edges(), the one loader of the edge file, keeps it (side_kits.use()), so side_compose's plan has it
  (side_kits.record()'s ruined kit); side_pieces.run() and side_frames no longer call use().
- side_kits.door_mesh(): a face's look only where the doorway's file is a look's (way_piece()'s answer), never chosen over its file.
- Forbids (facts.json wall.wears, tests/test_side_kit_t2.py OTHER_COPIES, at 0): CaveKit.mouth_piece(, the mouth rule outside kit_face.gd,
  `side_kits[side] if (door`, `way["doorway"] = {` in bake, sk.use( outside coarse_bodies.py, door_mesh's `not way["file"].startswith(WALLKITS)`.
- Not copies (left): RoomArches' words' arch (edge.arch; CaveKit.mesh(piece, "worked", "") is the dungeon gate for a kit-less stated arch),
  PortalIcon's own arch, legend_house (no doorway segment). Runtime walls still take the family's pack and are dressed (walls, not ways).
- Needs the edge bake (kit_face.gd) for the void doorways; an edge file baked before it gives a void way no doorway (kit_edge() then lays none).

Slice r8b (Cities worker, 2026-12-05, wide8/cities-owners): the plan names each stretch's owner; decide() answers who lays a leaf way; underwater rooms keep their bottom.
- side_stretches.plan() returns {key: [(lo, hi, owner)]} (Fable's review, new path 5); spans_of(), owner_of() and outside_of(rows, outside) are
  its views (outside_of no longer looks for "the outside key covering most": it reads the plan's owners); others() names who lays each island.
  side_pieces.ceded_owners() (a majority guess on the laid pieces) is deleted: run()'s `ceded_to` is owner_of() of the plan's rows.
- side_kits.decide() (new path 4): 'client' only where a face's room is another pass's or one face alone (lone_face()); a leaf way between rooms
  of this world whose kit no pass has modules for answers None and is composed as any way, its course with the gap. Deleted: side_pieces
  land_way_course(), kitless(), prepare()'s kit_client+leaf_way branch, side_frames.lay_storey()'s kitless branch.
- Seats closed by classification (new path 6): 112324 W, 116554 S, 116555 S are UNDERWATER rooms (a murky pool's rotting-plant door, a sunken
  wreck's plank doors): real doors, the wall should stand. side_frames.flat_ground() marked UNDERWATER as surface water (T9 dropped every stone);
  SURFACE_WATER (WET_TERRAINS less side_bodies.UNDER_WATER, room_floors' "UNDERWATER keeps its bottom") marks it now. The wholly-wet -> `land`
  rename in candidates() and lay_storey()'s land rows of ways are deleted.
- Trial (world copy, side stage, before = 4ca1051a7): unseated 0 -> 0, T0-T10 0, unproven 4 -> 4, held_shared 0, double 0 -> 0, one_floor 9;
  positions 9012 -> 9057, course pieces +421 (the 3 seats, other underwater frame rooms' sides), ways framed 474 -> 477. Underwater walls are
  a first visible change: wants a look. Items 4+5 alone: side_pieces.bin byte-identical to before.
- Left (not done): prepare()'s seated/interface/city skips, run()'s inline `land` set, side_frames drop_keys()/`beside`, side_kits.lay()'s
  over/twin ways (see <storage>/wide-1203/r8b-STATE.md); side_compose.plan_openings() still makes kit_client from a doorway piece "client".

Slice r8a (Cities worker, 2026-12-05, wide8/cities-ways): the Fable review's follow-ups 1, 2, 3, 8 (storage/coordinator/FABLE-REVIEW-fixes-1205.md §1).
- (1) KitFace.doorway() decides the doorless arch alone: a doorway prop with no door is a bare gap first (before a mouth and an open archway, the
  order the bake laid through doorless()); bake/side_kits.py doorless() returns the edge's doorway as it is (no arch branch, no fallback for old
  edge files). tests: test_side_kit_t2.py DoorlessReadsTheEdge (every case), edge_kinds_smoke.gd doorway_owner() (the decisions).
- (2) The game reads the baked annotation: EdgeWay.from_dict() keeps KitFace.ANNOTATED (`kit_facts`, `doorway` above all); KitFace.side_record()
  reads it as it is. A record made live (overlay stamp moved by a hand edit or a find; a made map with no table) is annotated once per edge object
  (its facts must follow the live overlay; memo on the object). MapRoomView.side_record() keeps it per side for the build; way_answer() and
  open_arch_kit() are deleted (were up to 3 full two-face evaluations a side, uncached).
- (3) One chooser of the piece: build_cave_boundary() stands the edge's doorway (MapRoomView.side_doorway()); CaveKit.segments(opening, piece, wide)
  only lays the side out round it; a way that climbs through a kit wall takes KitFace.climb_doorway() (doorway() as a mouth with no door or prop);
  doorway() returns `of` (the piece whose file it is) and a file for "client". The room's own kit sides now stand what the bake stands (an open way
  through an elven kit: its archway, as the bake has; no more RoomArches.elven_open() gate in the room's builder). WayOpenings.choose() stays: it
  picks the way kit's piece (way_arch, way_mouth...) for a wall with NO kit, a different fact. door_mesh() chose the look's face again (cave,
  building first) where way_piece() took face a: deleted; way_piece() orders faces by cause (KitFace.by_cause()).
- (8) One pack rule: KitFace.face_pack(); annotate() writes each face's `pack`; way_piece() asks face_pack(); side_kits.own_module() reads the face's
  `pack`, else the kit's base pack (the kit's stand-in for a slot it lacks), else NoKit.
- Forbids by shape in facts.json wall.wears only (OTHER_COPIES deleted from the test: one list, tests/test_fact_owners.py holds it), each code-only
  (`^[^#]*`): KitFace/CaveKit .way_piece/.doorway/.mouth_piece( outside kit_face.gd, a gate file built (`%s/gate`, `+ "/gate"`, WAY_FILES[),
  ResourceLoader.exists(CaveRule.ROOT, CaveRule.FAMILIES[ / .get(, `return ... PACKS[family]`, `.update(piece=`, a doorway written after the edge
  bake (known: bake/gem_fronts.py blanks a gem-fronted way's doorway: a follow-up moves that rule into doorway()), sk.use(.
- Needs the edge bake: an edges file baked before r8a has no face `pack` (own_module() stops on a pack-less worked face with no kit) and no
  doorway `of` (the room's kit sides then stand no arch).
- Left (ticket-worthy): KitFace.doorway() stands the kit's arch in every open way through an elven kit (S4b B11b) while DoorLook.elven_open() (the
  user's Q3 rule: none over water, where the words say "open to", on a wide street, outside a city only an exit's) decides edge.arch: two rules
  on whether an elven open way has its archway.
- r8b (same branch): the elven archway has one decider, the user's rule. KitFace.doorway() stands an open way's `gate_open` only where the edge's
  `arch` is "elven_open" (EdgeWays.lay_looks(): DoorLook.elven_open(), with its exceptions: water, words that say the side is open, a wide
  street, outside a city a way that is no exit's); elsewhere a kit whose doorway stands open leaves a bare gap (no B11b arch). The edge's arch
  and its doorway agree by construction (edge_kinds_smoke.gd elven_arch_owner(): each exception, no arch). Look change: elven open ways the
  rule excludes lose the archway the bake stood there. room_arches.gd's stale open_arch_kit() comment fixed.
- r8b, not done: gem_fronts.fronted()'s doorway blanking cannot move into doorway() as asked without a stage change. The edge bake (GD,
  bake_edges.gd) runs before the surface stage; which ways a gem fronts comes from the hand gem rows resolved in Python (socket_bed.resolve():
  rooms on the map, the piece's gem block) and is undone after the fit check (gem_fronts.after_fit()/restore(), FAILED_KEEPS_OLD), both after
  the edge bake. Options for a design call: (a) a GD reader of the resolved gem rows in the edge bake (a mirror of resolve(), plus a
  fit-check flag the edge bake cannot know); (b) doorway() reads a `portal.gem` mark and the Python stage only marks, but then the doorway in
  the file is stale until a reader asks again (readers decide again); (c) keep gem_fronts as the one post-bake writer, documented as the
  doorway's second stage (its known copy in wall.wears stays).

Slice r8c (Cities worker, 2026-12-05, wide8/cities-stacked): one rule for "these two rooms are one over the other" (Fable review finding 7).
- Owner: bake/coarse_bodies.py (fact room.stacked, facts.json, drawn_check the census --stretches). Its levels, each defined once:
  above() (not at one floor, side_stand.FLOOR_AGREE), way_apart() (a way's storey, WAY_APART 2.0, was side_small.STOREY_APART),
  storey_apart() (a wall's height of the lower room at its scale, wall_of()); drawn_rect() and rects_share() (grid.rects_overlap(), the
  one rectangle overlap). stacked() = one rectangle + a storey apart; drawn_apart() = one rectangle + not at one floor.
- Readers: decks_of() asks stacked() (its separate `f - base >= DECK_APART` test gone: rooms of one cell on rectangles that do not
  overlap are no longer split into decks); side_stretches.drawn_together() asks drawn_apart() on the overlapping pair itself (was any
  overlapping pair + below()/storey_apart() over the edges' other rooms); side_small.storey_apart() and same_place() ask way_apart();
  below() asks above(). Deleted: one_rect(), side_stretches over()/rect(), STOREY_APART and same_place()'s inline overlap (forbidden).
- Tried and kept out: a way's storey at the wall's height (the one "storey" for all) fails T3 in Moria storey -5 (95999:south|96000:north,
  a thicket of a room 2-4 units off in the way): the 2.0 level stays, now named. Whether that thicket really stands in the way is a finding.
- Measured (world copy, side stage, before 4ca1051a7 / after 326718e5b, one census code): T0-T10 0, failures 0, holds unproven 4 -> 4;
  double 0 -> 0, one_floor 9 -> 9, end_meet 169 -> 167, own_corner 3929 -> 3938, pseudo 505 -> 499; T0 listing twin 12 -> 16.
  Pieces changed on 164 of 39902 keys: 29 in Moria (37315-37325, 37371, 37391, 37886/37911, 96671/96971/96979, 96672|116587), 135 on
  the land (112954-113193, 113726/113727, 101908-101929, 111407/111687/112026-112028); not yet attributed to decks_of() vs
  drawn_together(), no picture. Tests: tests/test_rooms_stacked.py (made rooms: one over the other, side by side, overlapping
  rectangles a storey apart, corners touching, same floor, half a storey at full and half scale; every reader agrees with the rule).
- Follow-up (r8c-2, after the coordinator's trace storage/wide-1203/r8c-trace.md: all 164 keys from decks_of(); 4 sides lost): side_compose
  paired twin sides by (p, q, z, deck), the deck standing in for "same floor"; miniatures side by side in one cell (rects touching, 4.6-13.9
  apart) now share deck 0, so 113193:west| (twin of 112956:east|), 114558:west|, 37323:north| and rest:south/37316#0 were held with no pieces.
  Now side_compose.twin_of() pairs by (p, q, z) and the one rule: rooms coarse_bodies.apart() (storey_apart() or drawn_apart()) are no
  twins, the side lays its room's own composition (own_side(): kit, canopy, else the line's course).
  Deck key gone from the pairing (forbidden). untwinned()'s aired() skip kept: it still decides twins at 0.3 to a storey apart in the open
  air (land on a slope), not redundant. Test: tests/test_rooms_stacked.py TwinsByTheRule. NEEDS the census rerun on a world copy (the four
  sides back; 113193 stands 3.4 over 112956, under a full wall: whether it comes back depends on its cell partner, check it by name).
- Decision (Cities, 2026-12-05, r8c): the refactor must not lose walls main lays. In decks_of(), rooms in one cell a storey apart by the
  one rule (storey_apart()) get their own deck whether or not their rectangles overlap: the old in-cell split, now inside the one function
  (coarse_bodies.stacked(one_cell=True)), not a second path and no untwinned()/aired() change. 113193 (3.4 over its full-cell neighbour
  112956, under a full wall's 4.15): see the measurement below; if still held, a question for the user.

## Decisions

- 2026-12-04, the Coordinator, under the standing rule "two storeys keep their own walls": where two rooms stand on one rectangle a storey
  apart but in one deck, the upper room's course stands at its own floor, not the lower one (Grey Havens 101441 over 101440, Bree
  120174/120177, 113280/113281, 118069/118054). Fable's warning kept: 101441's west wall never stands at the lower floor over 101440's door.
  Made in coarse_bodies.decks_of() (a wall's height at the room's scale; slice r6).

## Requests of 2026-12-01 held here (verbatim; filed 2026-12-02)

The user's own requests from their install, analysed in the root-cause run and taken off the requests Worker once held by this
ticket (the user, 2026-12-02: "If the tickets have either mapedit OR fix ticket filed, then they may be removed"). The picture of
each is kept at <keep>/finds/request-pictures/<request id>.webp.

- REQ-05, request 54dfc7fff1e4ae72e65c42f198a7f8de, 2026-12-01 20:35, room Entrance to the Burial Grounds (3978): "such an irongate looks weird with just a fence next to it"; picture <keep>/finds/request-pictures/54dfc7fff1e4ae72e65c42f198a7f8de.webp. New to this ticket: an iron gate with a plain fence beside it: the side course at a gate.
- REQ-09, request e15803eac2c2ab63cc319f4c1816ffed, 2026-12-01 20:42, room An Old Barn (15929): "double walls in the miniature, hehe. FABLE IT!"; picture <keep>/finds/request-pictures/e15803eac2c2ab63cc319f4c1816ffed.webp.
- REQ-18, request 9e406d9044df48739ef3f5965cf7a3de, 2026-12-01 21:02, room Rimy Cave (14961): "this cave consists of different materials - not quite normal, is it?"; picture <keep>/finds/request-pictures/9e406d9044df48739ef3f5965cf7a3de.webp.
- REQ-40, request cfa23f1ed536e42c301cefbefeacdf40, 2026-12-01 21:34, room Castle Yard (5047): "walls loom from all sides. Replace this bushes and strange side-wall with proper numenorean ruin walls at least. Also north should be without opening around the gate"; picture <keep>/finds/request-pictures/cfa23f1ed536e42c301cefbefeacdf40.webp.
- REQ-42, request 51087d2a39f3b01a9a19a9dd5d57f515, 2026-12-01 21:36, room Before the Castle Gate (5049): "and there. The old wall was not cleanly removed, i guess"; picture <keep>/finds/request-pictures/51087d2a39f3b01a9a19a9dd5d57f515.webp.
- REQ-46, request cfb5f365e6d2bc422a07ea31ba706045, 2026-12-01 21:39, room Fallen Inn (4725): "this staircase up - wtf is that? Where is the texture? It's just plain gray"; picture <keep>/finds/request-pictures/cfb5f365e6d2bc422a07ea31ba706045.webp.
- REQ-47, request 6df15fc75811adb6f3284ff911a10c16, 2026-12-01 21:41, room Dwellings in a Hidden Village (12338): "Something is wrong wioth the walls texture. its heavilly pixelated"; picture <keep>/finds/request-pictures/6df15fc75811adb6f3284ff911a10c16.webp.
- REQ-67, request b37e93378c46673ab796f44b93bf4900, 2026-12-01 22:21, room An Old Grave Chamber (116335): "Double walls.  or actually quadrupple of walls. one double wall opens but the second set of double walls stays standing and the exit is still shut"; picture <keep>/finds/request-pictures/b37e93378c46673ab796f44b93bf4900.webp.
- REQ-68, request fec4fb2dcd695288ff52be43ff48639c, 2026-12-01 22:22, room Troll Home (118892): "columns are in the rock walls"; picture <keep>/finds/request-pictures/fec4fb2dcd695288ff52be43ff48639c.webp.

## Covers (2026-12-02)

Open P1 fixes that are cases of this ticket (each carries `covered_by: "FIX.793"`); its proof checks each one's acceptance:

- FIX.663: Miniature wall remainders after batch D4b: Rushey 3176 kit wall across a portal way, Grey Havens 1616, secret-
- FIX.666: Small-room courses laid along a multi-cell run, far past their own side (side_small.lay; Fornost A077, MAPEDIT

Slice S5a (2026-12-17, fix/793-s5-c4-1217): the hewn kits take the shell's hewn stone. `cut_rock` and `dwarven_cut` drew
`hewn/wall_Image_0.jpg`, grey spread 8.4 (other kits' walls are 11.5 to 36), so a hewn chamber read as one flat colour (MAPEDIT.1256,
116335). The kit table names the stone a kit is drawn in (`"stone": "hewn"`, WallKits.stone_of()); MapRoomView's kit materials
(shaded_material, kit_surface_material, wall_rock_material) draw such a kit through RockMass.rock_material in that stone, which is the
cave shell's Rock050, in the kit's drawn colour. Wall fading now asks Palette.fades() (palette and rock-mass shaders) so a stone wall
still fades in front of the player. Rule test (tests/test_wall_kits.py TheKitsSurface): a kit whose wall picture has no grain names a
stone. C4 (6859 Hidden Burrow): 6859 and 116335 are `cut_rock` rooms underground, so the shell-against-kit pair there was hewn stone
against a flat picture; both now draw Rock050. Whether two courses also stand there needs one picture after the package bake.
Left of S5: `MaterialRule.surface_of()` as the one resolver for WallPieces' earth and timber looks and WayMaterial (pictures at a
stated texel density), a place of few rooms taking one stone, and T5's check that no wall or way builder makes a bare-colour
StandardMaterial3D. Building rooms' surfaces wait for the house kit (FEAT.633).

## Validation

Named checks: a new test: test_one_course_per_stretch.py (to be written by the fix: no closed stretch carries two courses, and a whole-wall kit is laid once).

## Capture

Capture rooms: 15929, 18106, 2463
Look from the west at the old barn's west wall, then from the east at the inn.

## Verification 2026-12-19: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> no: 2463 (2463-close, 2463-play-north) still has bare remainders: loose grey wall stubs standing alone on the grass east of the room, a row of short broken pillar stubs, and a short lone wall piece by 'NOT MAPPED' in the south. 18106 (one timber wall a side) and 15929 (one ruined course a side) look right. Failed before, same complaint.

Look at: room 2463, east and south, eye height

Pictures:
- <storage>/ticket-shots/2026-12-18-164613/FIX.793/15929-play-north.png
- <storage>/ticket-shots/2026-12-18-164613/FIX.793/15929-play-south.png
- <storage>/ticket-shots/2026-12-18-164613/FIX.793/15929-overview.png
- <storage>/ticket-shots/2026-12-18-164613/FIX.793/15929-close.png
- <storage>/ticket-shots/2026-12-18-164613/FIX.793/18106-play-north.png
- <storage>/ticket-shots/2026-12-18-164613/FIX.793/18106-play-south.png
- <storage>/ticket-shots/2026-12-18-164613/FIX.793/18106-overview.png
- <storage>/ticket-shots/2026-12-18-164613/FIX.793/18106-close.png
- <storage>/ticket-shots/2026-12-18-164613/FIX.793/2463-play-north.png
- <storage>/ticket-shots/2026-12-18-164613/FIX.793/2463-play-south.png
- <storage>/ticket-shots/2026-12-18-164613/FIX.793/2463-overview.png
- <storage>/ticket-shots/2026-12-18-164613/FIX.793/2463-close.png

## Map-edit package 2026-12-21

Rooms to add to the acceptance, from the map-edit wave of 2026-12-21:
- 109774 (MAPEDIT.1217): "one column here has no proper texture"
- 6169 (MAPEDIT.1247): no wall on its south edge at the last check; dark plates lie north and west of it. Check together with FIX.957.
- 116335 (MAPEDIT.1256): "Still simple one color texture."
- 13420 (MAPEDIT.1324): "Still no walls covering space left and right from this entrance into the cave"
- 13143 (MAPEDIT.1325): "western room needs to block exitns north and south. This is an instance icon, it has to take care of the sides"
- 118095 (MAPEDIT.1383): "and what is this set of walls? Thick, double. whitish"
- 13404 west (MAPEDIT.1290): a worked elven room wears its cave neighbour's rock on its own face. Read: `cave_masonry()` in `tools/found_gd/rooms/map_presentation.gd:27-38` and its twin in `bake/room_rules/room_facts/presentation.py` give the neighbour's family first. Acceptance: 13404's face is elven stone and 13406's stays rock.
- 13235 north (MAPEDIT.1144, 1145): 13 rocks and 4 bits of fence, where its indoor neighbours have walls. A hand line closes it in the map-edit package of 2026-12-21. Acceptance: a list of closed sides of INDOORS rooms with no wall piece.
- 5047 and 5048 (MAPEDIT.683, 728): the castle walls stand by hand lines in the map-edit package of 2026-12-21.

Capture lines: `pillars:109774:orbit:180:0.6:30`, `cellar:6169:eyes:180`, `walls:116335:eyes:0`, `stone-house-front:13420:side:north`, `icon-sides:13143:side:west`, `log-yard:118095:orbit:0:0.6:8`

## Request link 2026-12-22

the ticket's own covered reports; the intake held each request for this ticket, words and room checked (requests 2e3a7c805e1a6f95ff0fca86c96a06fe, 54dfc7fff1e4ae72e65c42f198a7f8de, e15803eac2c2ab63cc319f4c1816ffed, 9e406d9044df48739ef3f5965cf7a3de, cfa23f1ed536e42c301cefbefeacdf40, 51087d2a39f3b01a9a19a9dd5d57f515, cfb5f365e6d2bc422a07ea31ba706045, 6df15fc75811adb6f3284ff911a10c16, b37e93378c46673ab796f44b93bf4900, fec4fb2dcd695288ff52be43ff48639c)

## Note 2026-12-29

Measured on the baked world of main (nb12), 2026-12-29: walls laid twice (python3 -m bake.tools.place_walls_census --stretches) 17 positions in 6 places: 14411 north and east (each key with itself), 109553|109559, 103262|8615, 102808|102844, 60224|60230. Dungeon kit pieces 0. Miniatures' overlap_sides 7, 4 of them at space:road-to-the-hill (2427, 2428, 2432, 2463). side_closers_census: 74 closed sides with no closer in 53 rooms, 28 partly closed. The plan's text above describes the state of 2026-12-02. Asked House kit and Bake what is still theirs; pictures ordered.

## House kit's answer 2026-12-29

Arch House kit: nothing open or planned on this ticket, no objection to the session Ten map edits 1227 taking the rest. integration/house-kit-bake-1229a changes wall edges at 109553, 109559, 103262, 8615, 102808, 102844, 60224, 60230, 2427, 2428, 2463; not at 14411, 2432, 118095. So measure again after the bake of 2026-12-29, and branch overlay edits for these rooms from main after it. Before closing: --stretches on the new world, pictures of the rooms in Map-edit package 2026-12-21, and the user's word.

## Closed by the user, 2026-12-29

> Close it then

Source: chat with the session Ten map edits 1227, after it reported FIX.793 mostly fixed (17 doubled positions in 6 places, no dungeon pieces) and proposed closing it with the rest in one small ticket. Recorded by 7c9c9544-631c-59f0-8b4a-404938212f80.
