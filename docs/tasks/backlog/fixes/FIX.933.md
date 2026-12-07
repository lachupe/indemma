---
id: "FIX.933"
kind: "fix"
status: "needs-verification"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
landed: "80a0e2f723bf 2026-12-05"
stage: "shots"
prove_by: "test_city_ring.py,test_leaf_seat.py,test_door_fit.py"
stage_note: "landed 2026-12-05; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply"
---

# FIX.933 — A city's own leaf way with nothing laid: the city lays no course, its seat reads course:city
## Goal and scope

Found in FIX.922 slice 5 (Fable's decision B, 2026-12-05: "City keys (115146 N, 115198 S, 13228 E): the city's own wall lays the course
and carries the opening. Same rule; the city holds the key, so the city is the owner."). The user's words: "refactor, not per-case fixes".

The class: side_city.own_keys() gives the city a way through a town's outer edge (a door or gate, `outer_faces()`) and an entrance between
the land and a frame (`entrance_between()`). bake/side_pieces.py run() then lays nothing there (`outside` CITY_DRAWN; a drawn portal key is
in `city` too), and face_walls() reads the seat as `course:city` ("the city draws its walls"). But a city whose town has no ring
(city_ring.plan(): world["ring"] kinds) lays nothing on such a key: no ring course, no town_wall chain. The leaf stands in nothing, and
the seat check counts it closed (tests/leaf_seat_ratchet.json unseated 0 hides it).

On the 12-05 bake (side_pieces.bin header `city`, no ring row): 115146:north|115237:south (a drawn portal into space:barren-hillocks, a
hidden heap door, closure rock), 115198:south|115563:north (a hidden thicket door, closure hedge), 13228:east|13236:west (a field gate,
closure fence). Named holds of FIX.922; door_fit.py report() lists them "unowned".

Owned paths: bake/side_city.py own_keys(), bake/side_pieces.py run() (`outside` CITY_DRAWN) and face_walls() (`course:city`), bake/city_ring.py
(course laying: lay_course(), clear(), course_cut()).

Fact and owner: face.wall (bake/side_pieces.py:face_walls()); way.side_opening (bake/side_pieces.py:cut_of() for a way with no doorway piece).

## Acceptance

- One rule, no list of keys: a city's own leaf way is laid by the city's pass with the course its edge's closure names (fence, hedge,
  rock: as city_ring lays a course ring's gate, the way's gap kept, course_cut() its opening handed to cut_of() as `gate_cuts`), or the
  key is not the city's (own_keys() keeps only what the city lays).
- face_walls() answers `course:city` only where the city laid something on the key; nothing laid is `none` (a T8 failure), never a seat.
- tests/leaf_seat_ratchet.json most.unseated stays 0 (the three are laid, not held); door_fit.py report() lists none of them "unowned".
- Nothing dropped, no leaf standing free, WayObject invents no opening (Fable 12-05).

## Validation

python3 -m pytest tests/test_side_city*.py tests/test_city_ring.py tests/test_side_pieces.py tests/test_leaf_seat.py tests/test_door_fit.py;
the side stage on a world copy (the three keys laid, cut_of() rows written); the ratchet on the shipped rows after the bake.

## Decisions and evidence

- FIX.922 slice 5 (branch wide10/doorfit-r2): not built there; no world-copy run was allowed in that slice (a bake package ran), and
  answering `none` for `course:city` alone would lift the unseated count over its ceiling (it rises only by the user's word).

## Handoff / resume

Updated: 2026-12-05
Commit: wide10/doorfit-r2
Implemented: nothing yet (the record).
Validation: none.
Next action: lay a city's own leaf way's closure course in the city's pass (city_ring), measured on a world copy.
Blockers / unverified: the side stage world of these three towns not read (which town each belongs to).

Slice 1 (2026-12-05, branch wide12/city-keys-933):
- Rule (one decider, the city's pass): city_ring.own_ways(), called in side_pieces.run() after place_rings(): a key the city keeps
  (side_city.own_keys()) whose row hangs a leaf (leaf_way()), with no ring standing on its side (plan() row with no `why`) and no doorway
  piece (edge doorway.opening), gets the course its side record names (course_kind(): fence, hedgerow, cliff_face) laid on the side's line
  under ring_key(room, n, "way") (shown with the room of this pass's world, whatever frame the other face is in), the way's corridor kept
  clear (way_apart() where its face laid none); its gap is the opening (course_cut() into gate_cuts, read by cut_of()). face_walls()
  answers `course:city` for a leaf only where the city laid something (gate_cuts or the ring's `apart`) or a doorway piece stands; else none.
- Not taken: dropping the keys from own_keys(): 115146 would stay a pair key across two frames (side_portals.apart() keeps a city entrance
  whole) and the client drops a pair key framed by neither (SidePieces.framed_here()).
- World copy (edge step re-run, main's coarse marks, side stage --stamp; storage tmp/w12a/df): T0-T10 all 0; unseated 0; door_fit misfits 3,
  all unowned (101674, 15689, 9083: FIX.934). The three fit: 115146 N open 2.6 x 3.11 (rock, 21 pieces under ring:town/115237#way.0),
  115198 S open 2.6 x 2.2 (hedge, 19), 13228 E open 2.6 x 2.01 (fence, 13, laid in the dunlending-hut frame). No other key laid by the rule.
- Tests: tests/test_city_ring.py CityOwnLeafWay (3, made maps); test_side_city*, city_ring, side_pieces, leaf_seat, door_fit, place_walls,
  fact_owners, code_stages, side_portals, side_frames: 346 pass, 1 fail = door_fit Ratchet on the shipped rows (468 > 6, the pre-existing
  form-rule estimate until the bake, slice 6c). facts check ok (way.side_opening record names own_ways()).
- Seen: the cut's width is max(window, CLEAR_WAY) = 2.6 as the ring's course gates (117094), wider than the corridor clear() keeps.
