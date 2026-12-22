---
id: "FIX.535"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-12-12"
---

# FIX.535 — Walls in two layers: building walls and one city ring
## Goal and scope

The user, 2026-11-15, on the root causes FIX.532 found (the city code left town-footprint sides with nothing drawn; kit walls were cut
with no exit for other rooms' ways): "Lets fix the root cause. Each building must have walls. City walls are additional, around the whole
city. Higher, different. Not in every room - piers, sea, may be ruined walls stuff like that needs to be extracted from the room
description. When looking at miniature from the outside, this are the walls that define it's exits outside too." And, the same day, of
the village palisade: "About city walls - we already have palisade, though in one place only? Base it on it, if it fits, or replace with
new solution everywhere. This should be a system".

Two layers, one owner each:

1. A building's wall: a room's own side with no exit is its kit's wall from corner to corner (bake/side_kits.py; FIX.530's town side,
   FIX.532's whole walls). Unchanged here; the census holds it (`kit_gap`, `bare`, `interface`: 0 but FIX.532's three fall sides).
2. The ring: one wall round a whole town or village, standing out of the town's outline, of one kind per town, higher than a building's
   wall and of another look, with a gate where the town's way leaves. NEW: bake/city_ring.py is its only owner (towns(), plan(), lay()).

What stood before, each a separate path, now deleted or folded in:
- the stated town wall (regions.json `town_edge: town_wall`, Tharbad only) drawn by the game's own builders on every side
  `side_city.outer_faces()` named, a room at a time (`side_city.own_keys()`'s wall branch, the header's `city` list, `LowWallRun`
  `town_wall` and `build_wall_tower()`): 99 sides no census measured, 42 of them inside the town (a side on the stated edge facing a room
  of another area: the merloned walls in the middle of Tharbad);
- the palisade ring of a palisaded settlement as ONE RECTANGLE half a cell round its rooms with one gate
  (`side_frames.ring_pieces()`, six settlements);
- every other town (the Grey Havens, Fornost): no ring at all; an open street's outer side was FIX.530's room-high town wall, the same
  wall as between two streets.

Owned paths: bake/city_ring.py (new), bake/side_pieces.py (run(): the ring's call), bake/side_frames.py (lay(), lay_storey(), table_rooms(),
encode(): the header's `ring`; ring_pieces() deleted), bake/side_city.py (own_keys(): the wall branch deleted), src/runtime/rooms/low_wall_run.gd
(the town wall and its tower deleted), tools/place_walls_census.py (ring_census()), tests/test_city_ring.py (new), tests/test_place_walls.py,
tests/place_walls_ratchet.json, tests/architecture_smoke.gd (retired_ring_plank). Design: docs/current/room-rendering.md, "Walls in two layers".

## Acceptance

- Every side of a town's outline with no exit carries the town's ring or a stated exception (`ring_missing` 0).
- No ring's piece stands off the outline or between two rooms of the town (`ring_inner` 0), nor on a pier's, the sea's, a bridge's or the
  water's side (`ring_on_exception` 0).
- Every way out of a walled town has its gate or the ring's flanks (`gate_missing` 0); every way out of a miniature is drawn (`exit_bare` 0).
- One owner: no file of the bake but bake/city_ring.py names a ring's model, the game names no town wall model, `ring_pieces(`, `WALL_EDGES`
  and `build_wall_tower(` are gone (tests/test_city_ring.py OneOwner; tests/architecture_smoke.gd retired_ring_plank, allowlist 0).
- No ratchet rises; T0-T9 failures 0; walkable sides with no exit 0.

## Validation

tests/test_city_ring.py (the outline, a yard the town encloses, a field of the same space, a way into a place of the town, the exceptions,
the ruined wall, the kinds, the corners, the one-owner contract), tests/test_place_walls.py (RingRules on made rows; the shipped bake's ring
rows against the ratchet, asked once the header carries `ring`). Preview: tools/preview_bake.sh --steps=sides (bake/stale.py asks for the
whole land bake, as for FIX.532: it counts bake/side_*.py and the two src/shared files whose comments name the ring as the world step's
code; only the side pass's rules changed) with off-screen captures in arch:~/mume/storage/two-layer-walls-2026-11-15/.

## Decisions and evidence

Decided by Fable, 2026-11-15 (the user may overturn each):

1. The palisade's rectangle does not fit a city, so the new ring replaces it everywhere (the user: "or replace with new solution
   everywhere"). A rectangle cannot put a gate at each way out (a room off the rectangle's edge has its exit far from the wall), cannot
   leave a pier's or the sea's side open room by room, and on the land would fence in rooms that are no town's. The ring follows the
   OUTLINE: every side of a town's room past which the ground is outside the town. A palisaded settlement keeps the sides the edge table
   letters (`r`, Settlements.palisade_ring()) and its own gate model on its front way; its palisade now stands 1.0 out of its rooms, not
   half a cell out. What the old path keeps: the village palisade run and the settlements' gate models (the user approved their look).
2. The outline is found on the ground, not from the rooms' terrain: the lattice round the town's rooms is flooded from its border through
   what no room covers (city_ring.Outside). A yard or a gap the town's rooms enclose is inside (no ring); a field or the water of the same
   space is outside. Tharbad: 86 sides by the old rule, 44 by this.
3. A town's ring has one kind, the first that answers: a hand's word (city_ring.HAND: Lorien none, Caras Galadhon's wall is its green
   earth wall), the edge table's palisade ring, the area's stated `town_edge` (town_wall stone; hedge, fence, low_wall that course, laid
   as before by side_compose.town_courses(): Bree's hedge and the elven low walls are the user's accepted looks), then the rooms' words:
   a city wall named in 3 rooms or more is stone (the Grey Havens 20 rooms, Fornost 14), a palisade in 2 a palisade. A town whose words
   name no wall has no ring: a hamlet, a farm yard, a legend's home and an elven garden do not get a wall nobody describes.
4. A town needs 4 CITY rooms under the open sky (or the edge table's palisade ring). A hall whose rooms the map marks CITY is a building.
5. Exceptions are read, never guessed from terrain alone: a room whose NAME is a pier, quay, dock, wharf, jetty, harbour, landing, beach,
   shore, cove, ship, deck or gangway; a side the edge table leaves open by a stated reason (`open_by`: waterfront, sea, bridge, bank,
   hand) or marks `sea`; a side whose own sentence names the sea, the water, the river, the lake or the harbour; a water room across;
   water on the ring's line. A room whose words name a ruined, broken, crumbling or breached wall has the ring ruined there (the urgent
   batch's ruin run among the standing modules).
6. A way into a place of the town entered apart (a house, a cellar: another local frame) is no gate: the side keeps what it has (`place`,
   29 sides; Fornost's 23 house doors would each have had a gatehouse). A way to the land or to a field of the same space is a gate.
7. An open street's side with no exit gets the ring IN PLACE of FIX.530's room-high town wall, as the side's own pieces (a street is no
   building; every check and the game's one drawer see them). A building's side keeps its kit wall and the ring stands behind it
   ("City walls are additional"), under the pseudo key `ring:town/<room>#n`, as a gate's flanks and gatehouse do.
8. The ring stands 2.2 out of the outline: clear of a roof's eaves (MapRoof.EAVE 1.3) by half its thickness. At 1.0 the roofs swallowed
   it (first preview). Where the ring turns outwards the two runs meet at the corner and a stone ring stands its tower, but not on a jog
   one room wide (a tower every 16 units read as clutter); where it turns inwards a run stops 1.5 short, inside the run it meets.
9. Sizes are the models' own (no model is rescaled): the stone module 6.0 high, 1.4 thick; the tower 9.0; the palisade 2.4; the ruin run
   2.03. The stone ring is higher than a building's 4.15; the village palisade stays lower than a house, as the user approved it.

MAPEDIT.818, 822 (Tharbad 11511 west, 11566 north and south, "holes in the wall"): the stated wall was the game's own builders', a room
at a time, unmeasured; it is the bake's ring now and the census holds every side of the outline. See the pictures' verdict below.
FIX.534 item 2 (the 107 unmeasured `city` sides): 96 of them are measured now (the `city` bucket 107 to 11: gates and entrances).

## Handoff / resume
Census (tools/place_walls_census.py, extended: ring_census()), FIX.532's preview held against the new outline, then this branch:

| row | before | after |
|---|---|---|
| `ring_missing` (an outline side with no exit, no exception, no ring) | 214 (40 of them the game's own builders' Tharbad wall, 55 under the palisade rectangle) | 0 |
| `gate_missing` (a way out of a walled town with no gate or flank) | 11 | 0 |
| `ring_inner` (a ring's piece off the outline) | 0 in the bake; the game's builders' wall inside Tharbad unmeasured (42 sides) | 0 |
| `ring_on_exception` | 0 | 0 (excepted: sea 35, waterfront 25, water 10, bridge 3, a place of the town 34) |
| `exit_bare` (a miniature's way out with nothing drawn) | 0 | 0 |
| `city` bucket (sides no census measured) | 107 | 11 (gates and entrances) |
| FIX.532's rows: `kit_gap`, `bare`, `interface`, `twin` | 0, 0, 3, 23 | 0, 0, 3, 23 |

The outline: 600 sides (stone 234, palisade 69, hedge 127, fence 118, low wall 52), 79 gates. Other ratchets on the same folder against
FIX.532's head: d_soft_closed 5471 and 5471, T0's `drop` 66 and 66, walkable sides with no exit 0 and 0, T0-T9 failures 0.

Pictures (off screen, arch:~/mume/storage/two-layer-walls-2026-11-15/after, after2, after3; every one looked at):
- Tharbad (11506 wide, 11602, 11566): PASS. One wall round the town with towers at its corners and the gatehouse on the south way; the
  merloned walls that stood inside the town are gone; 11566's own walls stand whole.
- The Grey Havens' piers (1653 wide): PASS for the exception: no wall on the quays or in the water, the ring on the landward sides.
- A palisaded village (13964 wide): PASS. One palisade along the village's outline, the huts inside it.
- Fornost (3902): PARTLY. Close up the ring runs behind the guardhouse with its towers; from far some stretches behind roofed houses do not
  show, and the palisade gate's own timber towers stand where the stone ring meets them.
- Bree (117094 wide): NOT YET. Its ring is the stated hedge, still laid only on open rooms' sides (side_compose.town_courses()); behind
  its houses there is none, so the hedge does not read as one ring.
- A miniature from outside (107213): unchanged, its way in drawn as an arch in a wall; no outer ring of its own (no town).

Left over (each needs its own job):
- The hedge, fence and low-wall towns (Bree, the Shire, Rivendell, Valinor): the ring should lay their course on the whole outline, behind
  buildings too, in city_ring.lay(); today it only counts what town_courses() lays (`ring_missing` holds bare sides only).
- The houses of places entered apart (the game's LegendHouse and way-in house models, 34 `place` sides) stand OUTSIDE the ring: their
  footprints are not in the edge table, so the outline does not go round them. The table needs each place's footprint in its parent frame.
- The far view: some ring stretches behind roofed houses do not show from far though the pieces are in the file (seen close up).
- The symbols a town or a palisaded village is drawn as from outside (TownModel, PalisadeRing.stand(): the game's) do not read the
  ring's plan (its kind, its gates); MapPresentation.side_style() still answers `town_wall` for the edge bake's closure.
- Fornost's "Gate in the Palisade" 3902: the words name a palisade there, the ring is stone by the town's count of rooms.
- MAPEDIT.818, 822: Tharbad's wall is the ring now; a look at eye level at 11511 west is still owed. FIX.534 items 1 and 3 untouched.

## Handoff / resume

Updated: 2026-11-15 CET
Commit: branch fix/two-layer-walls (contains fix/place-walls, FIX.532: lands with or after it)
Implemented: the ring's one owner (bake/city_ring.py) with its census, ratchet rows and contract tests; the rectangle palisade ring and
the game's own town wall deleted.
Validation: preview bake (sides) PASSED three times with captures; the census, tests.test_city_ring, test_place_walls, test_side_listing and
test_doors_census green on the output; quick gate and handover check: see the stage note.
Next action: land with a bake (bake/stale.py: the whole land bake, as FIX.532), then the screenshot check on Tharbad and the Grey Havens.
Blockers / unverified: Bree's hedge ring, the places' houses outside the ring and the far view (Left over).

## Verification 2026-11-16: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> Grey Havens 1714: three or four gatehouse models stand in a row and over each other at one gate, the big one half-transparent with bushes and bank boulders poking through it; south of it lies a large bare grey slab with stray lines and one lone pale kit wall. Tharbad 11592: the quay rooms have pieces of wall only (a pale wall on half a side, low rubble, broken pale ruins, gaps between) and stand as a strip apart from the town. Tharbad's ring and 11537's own walls look right, but a dark upright slab with a dotted line floats outside the north wall.

Look at: 1714-play.png and 1714-playE.png (stacked ghost gatehouses), 1714-wide.png (grey slab bottom centre, pale wall at its corner); 11592-play.png north side; dark slab: 11537-play.png top right, 11215-play.png top right.

Pictures:

## Verification 2026-11-16: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> Grey Havens 1714 as before: two gatehouse models stand one room apart on a dark slab (a third battlemented top to the north-west), two loose battlement stubs west of the gate, bank boulders and bushes against the gatehouse, and a large bare grey slab with stray lines to the south and east. Tharbad 11491: the north ring keeps a low step beside the corner section.

Look at: 1714 (1714-play.png, 1714-wide.png); 11491 north ring (11491-play.png)

Pictures:

## Verification 2026-11-17: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> The ring exists with its own look, towers and gates (Tharbad 11602-wide.png, Grey Havens 1714-wide.png), but it is not 'around the whole city': at Tharbad's south side the houses left and right of the gate stand on the outline with bare cream walls and no ring in front (11602-wide.png, 11602-play.png), Bree's 117619 north has no hedge at all, and Fornost's west edge in 3902-wide.png shows houses with no ring. At the Grey Havens 1714 the ring is four separate wall stubs standing with their feet in the water round a sand room (1714-play.png); check whether that room should have walls at all. Pictures: storage/ticket-shots/1117-m1115bb.

Pictures:

## Acceptance 2026-11-17: broken

The user's words (tools/accept.py, 2026-11-17-1543.json):

> needs some fixing, see tickets

Pipeline 2026-12-01 (ticket cleanup): branch fix/towns-shots gone (2026-12-01); back to the open pool.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk close of the maybe-covered bugs: later work probably fixed it); not re-verified by picture. Triage evidence: bake/side_pieces/city_ring.py exists; acceptance 11-17 broken; branch fix/towns-shots gone
