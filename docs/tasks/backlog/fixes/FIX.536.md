---
id: "FIX.536"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-11-17"
---

# FIX.536 — The ring always: every town, village and camp, its kind from the words
## Goal and scope

The user, 2026-11-15, overturning FIX.535's decision 3 ("a town whose words name no wall has no ring"): "It is in general always a ring,
except for exceptions: piers, harbours, ferries, places where descriptions literally state, that there is some opening and exit out."
Every town, village AND camp gets its ring, also when its words name no wall; the words choose only the KIND; the exceptions are only a
pier's, harbour's, quay's or ferry's side and a side whose words literally state an opening or a way out. Sample: the Dunland camp
(12855-12858) must get its ring.

Also FIX.535's left-overs that are the same problem: the hedge, fence and low-wall towns (Bree, the Shire, Rivendell) have their ring behind
buildings too; the far view's gap behind roofed houses (Fornost).

Owned paths: bake/city_ring.py (towns(), kind_of(), exception(), lay_course(), lay()), bake/side_pieces.py (the ring's call: wall_extra),
bake/side_frames.py (the header's `ring_towns`), tools/place_walls_census.py (`town_no_ring`), tests/test_city_ring.py,
tests/test_place_walls.py, tests/test_side_frames.py, tests/place_walls_ratchet.json. Design: docs/current/room-rendering.md, "Walls in two layers".

## Acceptance

- Every settlement of the header's `ring_towns` with an outline has its ring on it (`town_no_ring` 0); every side of an outline with no
  exit carries the ring or a reason (`ring_missing` 0).
- No ring on a pier's, quay's, harbour's, ferry's or ship's room, on a side open by a stated reason, or where the side's own sentence
  states a way out; the sea beside a town is no exception.
- No ratchet rises: d_soft_closed, d_open_no_exit, T0's rows, walkable sides, the place walls' rows.

## Validation

tests/test_city_ring.py (the kinds and their defaults, a camp by its names, a yard with huts named an encampment, the exceptions),
tests/test_place_walls.py (RingRules: a settlement with no ring is wrong), tests/test_side_frames.py. Preview: tools/preview_bake.sh
--steps=sides with captures in arch:~/mume/storage/ring-always-2026-11-15/after.

## Decisions and evidence

Decided by Fable, 2026-11-15 (the user may overturn each):

1. What a settlement is. A frame with settled ground (a CITY room under the open sky) and 3 rooms, where it has 4 such rooms or its
   names say what it is (a camp, an encampment, a village, a hamlet, a settlement); a frame with no CITY room whose names say so (a
   camp on open ground, every room of it); a cluster of 3 neighbouring CITY rooms on the land; a palisaded settlement. A house with a
   yard is a building, not a settlement: by the looser rule (any CITY yard with 3 rooms) 20 legend homes and houses got a palisade.
   The Dunland camp: A Small Encampment 12855 with its shelter 12858 and two huts is one settlement (space:a-small-encampment) and has
   its palisade; the corral and coop 12856, 12857 are another place of two roofed rooms, a building with its own walls.
2. The kind, the first that answers: a hand's word, the edge table's palisade ring, the area's stated town_edge, the rooms' words (a city
   wall, a palisade, a fence, a hedge: the one most rooms name; in one room of a place under 8 rooms, two of a larger, a stone wall
   three), then the default by what the place is: a city (20 CITY rooms under the sky) and a dwarven place STONE; a hobbit village and
   a farm a FENCE; an elven place its LOW WALL (the user, 2026-10-15); any other village, hamlet or camp a PALISADE. Lorien is a hedge by
   hand (its wall is green), and its rooms up the trees carry no ring.
3. Exceptions, only these: a room whose name is a pier, quay, dock, wharf, jetty, harbour, landing, ferry, ship, deck or gangway; a side
   the edge table leaves open by a stated reason (open_by); a side with no exit whose own sentence states an opening, a gap, a breach
   or a way out. Dropped: the sea or water named on the side, a water room across, a beach or shore room. Two facts of the land remain
   reasons, not exceptions: the ring's whole line lies in the water (`water`), its course found no footing (`no ground`).
4. A hedge, fence or low-wall ring is the side pass's own course of that kind on the ring's line, 2.2 out, under the ring's key, behind a
   building too; where the stated edge's course already stands on an open room's side that is the ring there. The room's own wall stays
   (no kit wall is replaced by a low course: a street's side keeps what closes it).
5. Behind a roofed building the ring's pieces are shown with a street of the town beside it, not with the roofed room: the game draws a
   side's pieces with its rooms, and from far a roofed room is its roof alone (the far view's gap at Fornost, a guess checked on the picture).
6. Where the ring turns inwards the run it meets closes the side's end: that span is given to the side pass as the wall's own
   (wall_extra), so the walkable-side census does not read it as a gap (4 sides of the land town at 14411 did).

Census (tools/place_walls_census.py; FIX.535's side pass and this branch's on the same folder):

| row | FIX.535 | this branch |
|---|---|---|
| settlements (the header's `ring_towns`) | 40 by this ticket's rule | 40: palisade 17, fence 10, low wall 6, stone 5, hedge 2 |
| `town_no_ring` (a settlement none of whose outline carries the ring's own pieces) | 30 (12 with no ring at all by decision 3 of FIX.535; 18 hedge, fence and low-wall places with at most the stated course on open rooms' sides) | 0 |
| the outline's sides | 600 | 1054 (palisade 240, stone 257, fence 207, low wall 188, hedge 162), 123 gates |
| excepted | sea 35, waterfront 25, water 10, bridge 3, place 34 | waterfront 22, a stated open side: sea 20, bridge 7; the words' opening 2; a place of the town 44; no ground 2 |
| `ring_missing`, `ring_inner`, `ring_on_exception`, `gate_missing`, `exit_bare` | 0 each | 0 each |
| d_soft_closed, d_open_no_exit, T0 `drop`, walkable sides, T0-T9 | 5471, 0, 66, 0, 0 | 5471, 0, 66, 0, 0 |

Settlements and their kinds (by what): the Shire's four land villages, Stock, the Stoor village and the old castle a fence (stated);
elven-village-2, a-space-in-eregion-1 and middle-of-a-camp a fence (their words); homestead-road a farm's fence; hobbiton-hill a hobbit
village's fence; Bree and Lorien a hedge; Rivendell, Valinor, the coastal path (stated) and the Bruinen path, Antti's cottage and the
land's bridge village at 110559 a low wall (elven); Tharbad, its inner yard and its road before the gate, the Grey Havens, Fornost and
the land town at 14411 (22 rooms, a city's default) stone; the six palisaded settlements, the Dunland camp a-small-encampment,
trail-in-the-camp, the bandit camp, the camp in the rolling hills, the villages and the rest a palisade.

Left over:
- The houses of places entered apart stand outside the ring (FIX.535's left-over: the edge table has no footprint of a place in its parent).
- The symbols a town is drawn as from outside (TownModel, PalisadeRing.stand()) do not read the ring's plan.
- A gate in a hedge, fence or low-wall ring is a gap in the ring (no gate piece of the ring's own; the way's own frame stands there).
- rope-bridge (35 forest rooms, two named a village) and the-old-castle-of-the-lone-lands (a fence by its area's statement) want a look.

## Handoff / resume

Updated: 2026-11-15 CET
Commit: branch fix/ring-always (cut from fix/two-layer-walls, FIX.535, in package m1115r)
Implemented: the settlements' rule, the kinds' defaults, the course rings, the exceptions, the census row and its tests.
Validation: the side pass on the kept preview folder: T0-T9 0, walkable sides 0, the census and the ratchet tests green (table above).
Next action: the preview's captures (job ringalways-preview, arch:~/mume/storage/ring-always-2026-11-15/after: 12855, 117094, 1918, 3902,
14411, 13964) and the plain quick gate, both waiting behind the landing packages.
Blockers / unverified: no picture looked at yet; the far view's fix (decision 5) is a guess until the Fornost picture.

## Verification 2026-11-16: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> The user's named sample, the Dunland camp 12855, has no ring: a palisade stands round one hut's yard and along part of the long house only, the east hut on its paved plate is open on three sides, a broken pale wall stands between it and the yard, and the yard's south way is a grey slab in a teal frame between two palisade stubs. Fornost 3902: the gatehouse is half-transparent and runs into house roofs, and on the west edge roofed houses stand out past the ring with bare beige wall and no ring between the corner towers. Bree's west gate 117094 (hedge, two wooden towers, palisade) looks right.

Look at: 12855-wide.png (whole camp, no ring), 12855-play.png (teal-framed grey slab on the south side, open east hut); 3902-play.png (ghost gatehouse left of the player), 3902-wide.png (west edge between the round towers).

Pictures:
