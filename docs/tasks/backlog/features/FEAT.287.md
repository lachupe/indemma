---
id: "FEAT.287"
kind: "feature"
status: "done"
priority: "P1"
area: "feature"
renamed_from: []
owner: "unassigned"
closed: "2026-11-20"
---

# FEAT.287 — Sockets and gems: one bed in the land or a frame's floor that takes a model, a miniature or an instance front, with a fit check
## Goal and scope

The user, 2026-11-15 (special models session): "Normal cells in the game (frames?) should be able to receive a model,
which is seated as a gem into the socket. The model then serves as the model for the room or contains some special
objects for this room or even just surrounding. Instance may use it as an entrance ... Miniature may use the socket as
socket for its own terrain." Hard requirements: socket, generating a model, placing a model, working even in the
mountains; generating a model easy to describe and specify. It must work inside instances, and instances inside
instances.

What a player sees after this:
- A special place (Weathertop's crown, a palisaded village, a house, the Gabil Felak mountain-towers) stands whole in its
  room on a level bed; the land or floor meets the bed's rim with no hole, step or wall of fill; every way in stays
  walkable onto it.
- The gem draws the room's sides where it owns the room: no outside wall from the neighbours (the Dunlending hut). A
  city's outer wall stays its own layer.
- A gem that does not fit its room is not drawn broken: the bake names the room and the reason.

### Socket kinds (where the bed is)

| Socket | Where | Shaped by |
|---|---|---|
| land | the open world | the bake: the gem takes ~100% of its rooms' area on flat land, ~80% in the mountains (the user, 2026-11-15); the rim eases the land into the bed; where slope remains under the gem, its base reaches down |
| floor | inside an instance or cave, nested at any depth | the frame's floor: a spot on it, no land to shape |
| surface | a wall or ceiling | a mural (texture on geometry following the wall or vault, bent with it; never a flat picture, which flickers) or a carving |
| span | a model held above rooms below (the Great Causeway) | exists; NOT touched by this ticket (the user: "keep causeway as it is ... maybe much later") |

### Gem kinds (what goes in)

| Gem | Does | Sides |
|---|---|---|
| room model | is the room's look; the room stands on marked spots of it (a deck, a ledge, a tower's top) | owns them |
| object model | a special thing in a normal room | the room's |
| surround model | scenery just outside the playable area | none |
| instance front | the house or gate one enters, linked to its instance | owns them |
| miniature | its own terrain in the bed | owns them |
| mural / carving | in a surface socket | none |

### Two mechanics, chosen by the rooms

The user, 2026-11-15: "we likely cannot generate outside and inside of the items. This means, we still have two mechanics
which depends mostly on the rooms themself." Places like "in a trunk", "in a hornet nest", "in a tower" need an outside
look and an inside look.

- **A. Outside model + inside instance.** The gem is the outside only (an instance front grown to the whole thing). The
  rooms IN the thing are an instance whose room is drawn specially: its walls, ceiling and floor take the thing's inside
  look (round trunk wood, papery comb, a round stone tower wall), built from kits and textures in the frame (floor and
  surface sockets), not from a hollow model. No model is ever generated with an inside.
- **B. Rooms on, atop, under or beside the model.** The model stays in the world; a plain room or a miniature stands on
  it (the causeway's way: on and under). Where the character stands under or behind part of the model, that part fades
  for the camera. Built on the existing `src/runtime/world/wall_fade.gd` (WallFade already sees through a bridge over a
  swimmer and takes a covered bridge's roof off), not a second fade system.

A room's place on its gem (one value per room in the record; a group mixes them):

| Place | Example | Mechanic |
|---|---|---|
| on | 12998's village, a hut by its pond | B: the room stands on the bed (default) |
| atop | Weathertop's crown, a tower's top room, a deck, a ledge | B: floor at a marked spot's height; the way up climbs on the model or by the storey step |
| under | the rooms under a deck | B: own floor below; the fit check refuses a column or wall on its ways; the parts over the character fade |
| away | the gem in a neighbouring named cell or over several (the Tharbad gate, scenery seen from a ledge) | B: the socket is in the named cells; the fit check covers them |
| inside | in a trunk, in a hornet nest, in a tower, a hall in a mountain-tower | A: an instance with the thing's inside look; the gem is its front |

Rooms stacked over each other: the lower one stands on the bed, the upper one atop. The causeway is a span socket with
atop and under rooms: untouched, but the scheme covers it for a later move.

### Base: the miniature bed, improved

The user, 2026-11-15: the miniature bed is "exactly the approach we need to reuse or improve and reuse". Today
`bake/surface_plates.py miniature_terraces()` lays one plate at the median of the members' floors, which is why
miniatures float or sink (FIX.366). Improved:
- the bed's height comes from the ways in (every exit walkable onto it), not a median;
- the bed covers the gem's area share; the rim is land that eases to it (FEAT.216's 90/10, the user's 80% in mountains);
- outside the rim each room keeps its own floor (summits stay summits, rivers stay rivers);
- in a frame the bed is a spot on the frame floor.

### Fit check (the point of a gem)

A gem is placed only when its room(s) pass: drawn in place (not a miniature, not squeezed, unless the gem is the
miniature), big enough for the gem at its area share, no water in the bed, every way in reaches the bed's height within
the walk limit, the gem's size given in cells fits the grid (the causeway corner's lesson: arms 4 m into the
neighbours). A failure is a bake report line (room, reason), never a silent guess. Neighbour cells join a gem's group only
when named by hand (special cases such as the Tharbad gate). The same check warns when a hand layout file moves a room
off its gem.

### One record

One record per special place (FEAT.268's hand row -> bake fills -> runtime reads): rooms or group, socket kind, gem kind,
model id, size in cells, turn, base (pad or reaching down), what it replaces (sides, props, ceiling), marked spots
(where each room stands, where the doors are), later the playable area and its scale. The bake never opens a model
file: size and marked spots come from the record, written once by the model install step
(`meshy_kit/install.py`) from the model's description.

### Not touched

Entrances (icon present -> no other entrance; cave, hillside and other entrances as now: the user, 2026-11-15),
cave mouths and way models (`cave_mouth.seat_of()`, `way_model.seat_head()`), the Great Causeway's span.

### Replaced (deleted as each step moves its cases)

`miniature_terraces()`'s median bed; the hand prop line seating a whole model (`map_props.seat()` for the Weathertop
crown, layout_hand 4951); FEAT.118 P3's seat leftovers (`settle_on_land()`, `seated_space()`, `SEAT_LIMIT`) where the
bed covers them; `model_footing.gd` cut/draped for models that move onto sockets (not for entrances).

## Steps (each landable alone, one at a time)

1. The improved bed and the fit check on the land: Weathertop's crown (4951) moves from the hand prop line into a land
   socket; one stubborn village (12998 In Front of a Palisade, the Dunlending village: palisade ring, FEAT.201) as a
   miniature in a socket owning its sides (FEAT.216). Opus, about a day; preview_bake.sh of those rooms only when no
   package is queued.
2. Floor sockets in frames, rooms on and atop marked spots of a room model, the fade of mechanic B: the Gabil Felak
   hall's three mountain-towers (about two rooms each, Zirakzigil 119449 among them; FEAT.285 survey). Needs the models made.
3. Mechanic A: instance fronts and free-standing houses on sockets with the inside look of their instance (FEAT.271;
   707/709 first), then a trunk, a hornet nest, a tower.
4. Surface sockets: murals and carvings (Trader's Way 41: painted shops, blue sky on the ceiling; FEAT.285's halls), and
   the inside looks of step 3 reuse them.
5. Later: the playable area scaled in (FEAT.268, Durin's Bridge; the user: figures look small also from the next room);
   one simple model description and a script from description to request to installed gem with its marked spots.

## Acceptance (whole ticket; each step states its own)

- One bed code path in the bake for land and frame sockets; the old paths above deleted, an architecture check forbids
  them coming back.
- Rules tests, not map state: a gem's floor meets its bed within 0.05; every way into a socketed room reaches the bed
  within the walk limit; no side piece of a neighbour stands on a socket's rim; a gem failing the fit check is not drawn
  and is reported.
- Pictures per step, judged against the user's words.

## Validation

Per step: `tools/quick_gate.sh`, `tools/handover_check.sh`; one `tools/preview_bake.sh` of the step's rooms (never while a
landing package is queued or running) with off-screen captures.

## Decisions and evidence

- The user, 2026-11-15, special models session: socket/gem kinds as above; must work inside instances (nested too);
  mountains: the gem takes ~80% of the rooms' area; murals as textures on bent geometry, not pictures; neighbour cells
  join only when named (e.g. the gate of Tharbad); scaled-in playable area as a later package; causeway untouched;
  entrances, cave mouths and way models untouched; retire the live map editor (FEAT.286).
- The user, 2026-11-15: no generated model has an inside; two mechanics by the rooms (A outside model + inside instance
  with special walls, ceiling and floor; B rooms on/under the model with parts fading).
- Covers and supersedes on landing of its steps: FEAT.230 (model seats: step 1), FEAT.255's group seat (step 2; the
  causeway itself excluded), FEAT.216 and FEAT.201 (step 1's village, then all miniatures), FIX.366 (the median bed),
  FEAT.271 (step 3). FEAT.268 stays the scaled-in package.
- Code read 2026-11-15: no seat or socket exists; `overlay_schema.gd` has only `"seat"` as a land-rooms keep word;
  the bake sees no model (`bake/surface_io.py` passes only entrances).

### Step 1 decisions (the user, 2026-11-15, on storage-notes/sockets/STEP1-DESIGN.md)

- 12998's village stays an instance (`space:dunlending-hut`, 15 rooms, the user's 549-551 arrangement inside it). Step 1's
  second case is an INSTANCE FRONT in a land socket: an outside model of the palisaded camp (palisade ring, several huts,
  the pen) composed from existing pieces (no credits), replacing the one-hut icon (FEAT.276's complaint); the gate on the
  way in.
- Weathertop's north path, too steep once the crown's flat top is the ruin's full width: a stair cut into the hill.
- The new bed height only on the two step 1 places first; the other miniature places (about 24 whose ground would move,
  up to 2 m at 7) wait for the user's look at these two.
- The crown's base (left to the session): the drum stands on the grass with a few fallen stones at its foot from the
  existing rock props.

## Handoff / resume

Updated: 2026-11-15 (Europe/Berlin)
Branch: feat/287-sockets (step 1, slices 1-6 of storage-notes/sockets/STEP1-DESIGN.md done; no bake, no preview yet: round R next)
Slices 1-2 (the record, the bed): see the commit 09136f5d7. `OverlaySchema.gem_fault()` and the GEM_* vocabularies moved to
`src/runtime/map/gem_schema.gd` (`GemSchema`): slice 1 had grown overlay_schema.gd 103 lines past its size entry (test_file_sizes red).
Slice 3, the fit check (`bake/socket_fit.py`):
- `pre()` R1-R5, R7 on geometry inside `socket_bed.lay()` (R2 is the old `fits()`); a fail lays no bed, row `laid`/`drawn` false,
  `fails` [{rule, room, detail}]. `walk_faults()` (the straight-run estimate) is deleted: R6 is the corridors' own.
- `stairs()` after the corridors (surface_bake.build_constraints): a socket's compass way in whose corridor stays over its grade (past
  GRADE_TOL: a corridor bent to its need ends AT its grade) is laid again by `surface_corridors.corridor()` with `stair` (G_STAIR 1.0,
  S-bends kept); the row lists it in `stairs`; still steep = R6 fail, `drawn` false. `bake/side_land.py walked_ways(stairs=)` makes that
  way a made climb with built steps (`STAIR_CUT`), so its existing flight code lays the treads ("a stair cut into the hill"). No new stair
  system. NEED_PAD (1.2) named in surface_corridors.
- `post()` at the end of tools/planes_join.py (after the walked beds, before put_fine): the bed on the final land within 0.05 of its level
  and no way in left steep (side_land's new `steep_pairs`, surface `steep_walks` past their limit); rewrites surface.json `sockets`,
  log lines `socket_fit.line()`, `socket_fails` in the join's report.
Slice 4, the crown in the game:
- `WorldSurface.read_sockets()/socket_of()/atop_floor()` (only drawn rows); `GroundHeight.baked_floor()` gives an ATOP room its
  row's floor (bed + floor - sink), so 4951's frame is the flagstones' (the land under it stays the bed).
- `src/runtime/world/gem_stand.gd` `GemStand.stand()` (called in MapWindow right after MapProps.build()): the piece through
  `MapProps.kit_piece()` (the room's palette) at the bed less its sink, turned (front north at turn 0 as the hand line's facing 0), plus
  the row's `parts`. No ground read, no seat().
- The crown's base: three `amonsul_fallen_blocks` (existing piece) as `parts` of the gem row at the drum's foot on the diagonals, off
  the four gateways. Deleted: layout_hand 4951's hand line, the `amon_sul_crown_whole` kind (rules.json, registry.json).
- Tests: tests/test_socket_fit.py (each rule, stairs on stub and on a synthetic surface, post, side_land), tests/test_socket_bed.py
  updated, tests/gem_stand_smoke.gd (drawn rows only, atop floor, model bottom/floor meet within 0.05, parts on the bed, every installed gem
  piece's `floor` read from its model's upward faces, by the vertices' normals: the first version also counted the drum's underside).
  Run 2026-11-15: green. The crown's flagstones measured 2.38 over the drum's bottom, not the seat's hand-typed 2.36: the gem block
  (imported_pieces.json, amonsul-crown.json) now says 2.38 (4951 stands 0.48 over its bed, was 0.46). The three .uid files committed.
Slice 5, the camp south of 12998 (`gem.dunlending-village`, an instance front AWAY from 12998; space:dunlending-hut stays an instance):
- Bake: `socket_bed.lay()` rows carry `replaces`, `size`, the listed `cells` and, for a gem with an `enclosure`, its ring decided once:
  `enclosure.gates` [{side, offset, room}] by `gates_of()` -- one gate on the ring's side toward each room it is entered from (12998: north,
  middle), kept GATE_KEEP_OFF (7.25) from a side's end (the corner piece and half the gate; on the 14.4 ring a gate can only stand mid-side).
- Bake sides: `side_city.gem_keys()` (rows read by `footprints()` from surface.json `sockets`, drawn rows that `replace` sides): every side of
  a room on or atop the gem (4951's four) and every side along its footprint's outline (12998 S, 13000 E, 13004 W of the camp's cell) join
  side_pieces' `city` set: no piece, no frame, no gate there; the land pass lays land to the rim. Counted with the city sides in the report.
- Game: `GemStand.carrier()` falls back to the row's `carrier` (the bake's: the AWAY room whose plate holds the bed), so 12998 draws the
  camp: the parts on the bed plus `PalisadeRing.of_row()` (the bake's gates; culture from the record's enclosure, `dunlending`: the
  Dunland gate). `LocalSpaceRoot` stands nothing of its own for a space whose drawn gem is its outside (`GemStand.fronts()`,
  `WorldSurface.socket_of_space()`): no hut icon, no footprint ground, no runtime ring, no ModelFooting (as `outside: none`). The portal and
  its way in are unchanged; every other space's icon is unchanged.
Slice 6: `replaces: props` (`GemSchema.replaces_props()`, read by MapProps.build(): a room on/atop a drawn gem that replaces props loses
its word props, a hand prop stays: 4951). Architecture kinds `gem_seat` (Placement./MapProps.seat(/ModelFooting. in gem_stand.gd) and
`retired_gem_prop` (`amon_sul_crown_whole` in src), allowlist 0; tests/test_gems.py: no prop kind (rules.json, registry.json) and no overlay
but gems_hand.json names a piece with a `gem` block (the whole-model hand prop line cannot come back). The `space:` prefix test in both gem
rule readers became "an id with a colon" (architecture `space_family`).
Not done (decided): miniature_terraces()'s median stays for every other miniature (the user: these two places first); `palisaded_space()`
callers not counted yet (no runtime_ring_decider kind: the ring of every non-socket settlement is still the runtime's); bake
building_fronts still lays its hut-sized front terrace at 12998 S (entrance machinery, untouched; it terraces at 12998's floor = the bed).
Next: round R, one `tools/preview_bake.sh --steps` of 4950-4960, 4981, 12997-13005 when no package is queued, then at landing props_bake.sh
(layout_hand changed). Look at:
- the log's `socket ...` lines: both laid and drawn? any R-fail; which of 4950/4952/4960/4981 got a stair (`stairs on ...`), and whether
  side_land laid treads on it (side_land.json flights);
- captures: the crown from the four ways in (N from 4950, S 4952, W 4960, E 4981): drum on its bed, flagstones level with where 4951's
  figure stands (2.38), fallen blocks off the gateways, no rocky steps or ridge of the old sides round it, no word props (stones, walls) on it;
- the camp from 12998 (looking south: one palisade ring, its gate facing 12998, the round house, two tents, hearth and pen inside, no
  one-hut icon, no second ring or fence from 12998/13000/13004) and from above (the ring on the cell, the land up to it with no hole:
  UNVERIFIED whether the world's land is drawn on a portal footprint cell once LocalSpaceRoot lays no ground there; if a hole shows,
  let build_ground() run for the socketed front again);
- walking from 12998 south still enters the instance.
Unverified: no bake ran (stairs and post never ran on real land); G_STAIR 1.0 chosen, not tuned; whether the corridor at the stair's grade
and side_land's flight give visible steps over the whole north path; the camp's parts' places inside the ring (hand-picked, unseen).
## Preview 2026-11-16 (head e8e79086e, preview-mume3d-sockets; pictures storage/sockets-2026-11-15/before, after, sheet/)

Both gems FAILED the fit check (surface.json `sockets`), so neither was drawn:
- Crown 4951: R6, the ways 4950-4951 and 4981-4951 rise 9.12 over about 10 units, grade 1.0 even as a stair (limit 45 deg);
  4952 and 4960 got stairs. Not drawn means the ruin is GONE from the summit (worse than before: a bare flat top). Today's
  drawing reaches 4951 from 4950/4981 somehow (a climb or steep steps): R6 must accept the way kinds that exist today.
- Camp 12998: R6, the bed on the final land stands 0.51 off its level 8.97: a later stage moves the land after the bed is
  laid (find which; the planes pin or the entrance levelling in front of 12998). The old drawing (one hut + ring) stays.
Open for the user: when a gem fails, draw nothing (as now) or keep the old drawing until fixed?

## Fixes after the preview (2026-11-16, round R2)

- Crown ways 4950/4981 (R6): today's map reaches 4951 from 4950 by a steep face (hand summit LH.18 is steep toward the north, HS.121 holds the
  crown 9 over 4950; main's final land leaves 4950-4951 over the walk rule too), and from 4981 by a way the side land grades (it was walkable on
  the preview's final land; only the surface's corridor estimate refused it). The bed (15.3 across) leaves about 10 units of run for 9.1 of rise.
  R6 now takes the way kinds the map has: walk, stair (45 degrees), and past that a CLIMBED way (G_CLIMB 2.5, the map's way up a face): its
  stair stays laid (side land's STAIR_CUT treads where they fit), the row lists it in `climbs`, the final land's walk rule does not hold it.
  Only a way past a climb fails. No summit lowered, no hill flattened.
- Camp 12998 (bed 0.51 off): the AWAY bed is a rect of 12998's plate; the plane solve (tools/room_planes.py) re-solved 12998 as a free room
  (8.97 -> 8.64, tilt 0.057 east) and the bed rode that plane. One rule at the source: a plate that carries a bed (`socket` set: a socket's own
  or an away carrier) is held flat at the bed's level. 12998's own floor is then the bed's.
- A failed gem: `socket_fit.FAILED_KEEPS_OLD` (one switch, True = the session's recommendation, the user may overturn it). Rows carry
  `fallback` "old"/"none"; a surface-stage fail takes the bed out again (`socket_bed.unlay()`, corridors relaid); the game stands the gem's
  model alone at its room's floor (`GemStand.old()`), the room keeps its props, sides and icon (all keyed on drawn rows). A fail found on
  the final land (post()) cannot take the bed out: the land keeps it flat, the old model stands on it.
- Tests: test_socket_fit (climbed way, past a climb, climbed way exempt on the final land, surface fixtures), test_socket_bed (carrier held
  by the plane solve, unlay), gem_stand_smoke (old drawing rows).
- The game drew nothing of the camp: its row's `piece` is null and GDScript's str(null) is "<null>", a model not found, so GemStand stood
  nothing (and LocalSpaceRoot no hut, the front being drawn). `GemStand.piece_of()` reads it as none; the smoke holds it.

### Preview R2 (2026-11-16, head 63af162fe + the piece fix; pictures storage/sockets-2026-11-15/after3, the bake's own after2)
- surface.json `sockets`: both laid and drawn, no fails. Crown bed 16.52 (final land within 0.01), stairs on 4950, 4952, 4960, 4981, of which
  4950 and 4981 climbed. Camp bed 8.96 (final land within 0.01), gate north toward 12998.
- Final land (side_land profile across each side): 4952, 4960, 4981 within the walk rule; 4950-4951 steep (as on main today): the side land's
  stair fits no treads there (about 6 units of run for 9.1 of rise between 4950's stand and the bed), so the north way is the rock face of
  LH.18's steep north, climbed. OPEN for the user: the "stair cut into the hill" on the north path is not drawn; a real one needs a
  switchback stair (the corridor's S-bend is not carried into the planes' land) or room for it (a smaller bed toward the north).
- Pictures: the crown whole on its summit (gateways, flagstones, fallen blocks); the camp south of 12998 (palisade ring, gate toward 12998,
  round house, two tents, byre, fences), no hole, no old hut or second ring.
Next: the landing (props_bake.sh: layout_hand, rules.json and registry.json changed); the user's word on the failed-gem default
(`socket_fit.FAILED_KEEPS_OLD`) and on the north stair.

## Map edits of this class (intake 2026-11-20, linked 2026-11-21)

MAPEDIT.1110, MAPEDIT.1112, MAPEDIT.1113, MAPEDIT.1116, MAPEDIT.1118, MAPEDIT.1129: icon wrong kind or size (special objects). Fixing the class should close them; check each room when this lands.
