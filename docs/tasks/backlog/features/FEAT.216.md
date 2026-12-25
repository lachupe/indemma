---
id: "FEAT.216"
kind: "feature"
status: "done"
priority: "P1"
area: "geometry/sides"
renamed_from: []
owner: "unassigned"
user_word: {"quote": "Close", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25 (pasted cities and instances list)", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# FEAT.216 — A miniature is seated, not fenced: it takes ~90% of its space, the bake joins the rim as terrain, no plate, no neighbour sides
## Goal and scope

A miniature (a ruin, a farm, a hut, a village drawn as a small model in its room's space) is seated in the land, not fenced in
by its neighbours. The user's design, 2026-11-09 (answer to FEAT.215; draft:
storage-notes/discussions/TICKET-DRAFT-miniature-seat-2026-11-09.md):

1. **The miniature gets about 90% of the space assigned to it** (its room or rooms). The remaining ~10% at the rim is the
   bake's: connecting ground that lands the surrounding terrain onto the miniature, with no gaps, ledges or seams between the
   field and the place.
2. **No plate under the miniature.** It shapes its own ground in its 90%: dips, small hills, storeys, a treetop, its own
   buildings, palisades, gates, archways and the trails in and out.
3. **Neighbouring rooms lay only terrain toward a miniature, never sides.** The field lays no hedge, bank or wall along the
   miniature's cell. Today the field's closed sides lay a bank ring there, wide and doubled at corners (105509, FIX.419);
   that ring goes.
4. **The miniature decides its own sides, in the bake.** The bake composes its enclosure (palisade, hedge, wall), its gates and
   its open ways for it, on the building's own side (as S3.4 Q7, accepted 2026-11-08: the strip between is open ground).
5. **Best guess, then hand overrides.** A miniature has 4 (6) sides but may have exits in more directions, so which sides are
   closed is a guess. The bake's guess stands; the user corrects it by hand while checking the map (e.g. "bushes along the
   west of this room") through the overlay's existing per-room, per-side hand layer: `side_kinds` (OverlaySchema SIDE_KINDS,
   a hand side wins over readings) and `boundaries` for open/closed. The bake reads them for a miniature's sides like any
   room's. SIDE_KINDS grows only if a kind is missing (e.g. hedge/bushes, palisade). No new file.

The user's principle, 2026-11-09: **"the bake decides once; after-bake logic may move, hide, reshape or open what the bake laid,
but never decides again from the room words."**

Open for the planner: the 90/10 split for a miniature of one cell vs several, and at its storeys; the closed/open guess for a
miniature's sides from its exits when exits outnumber sides, and what counts as a gap in the enclosure; how the connecting
ground fits the land cover and landform work (it is land, not a side piece).

## Acceptance

- No side pieces from a neighbouring field along a miniature's cell, and no ground gap or ledge between the field and the
  miniature (pictures: the 105509 courtyard, one farm and one ruin miniature).
- The miniature's enclosure stands on its own side, with its gates and ways where its exits are. A hand `side_kinds` entry on a
  miniature room changes that side after the next bake.
- The ground inside a miniature can dip below the surrounding field (no plate under it).
- Rule tests on a synthetic miniature cell and its field (bake side tests), no map pins.

## Validation

Bake side tests; the edge bake's census before/after; off-screen pictures of the three cases above.

## Decisions and evidence

- Closes FEAT.215 (the user's answer: neighbours lay terrain only, never sides) and supersedes FIX.419 (the bank ring round a
  miniature's cell).
- Placed after the mains (sides, openings, exits).

## Handoff / resume

Updated: 2026-11-26 CET (batch D3, branch fix/batch-d)
Commit: see `git log --grep=FEAT.216` on fix/batch-d
Implemented: points 3-5 in the side pass, one module bake/side_miniature.py read by the stage and the census:
- own_side()/unbodied(): a side of an in-place miniature's room is its own, laid at the room's scale on its rectangle; a land body's mark
  (ridge, escarpment, forest, marsh, hand) on it is dropped for side_compose.compose() and side_pieces.run() and its verify alike. Cause of the
  rock-spike band across Fornost (3952 north MAPEDIT.615, 3973 FIX.370) and its rim boulders: the ridge/escarpment bodies' sides of its rooms
  (coarse_bodies.on_line()) laid at full size on the cell lines through and round its footprint.
- held_keys(): a land side (no face a miniature's room) whose line stands on a miniature's footprint (found `footprint`, the one footprint the
  client's ground and spaces.land_cells() read) for half its length or more, within MARGIN 3 units, lays nothing: held `miniature` in
  side_pieces.bin (the client's old builders stand down). A building's kit wall and a tree room's canopy stand all the same (kept()).
  The verify (T7/T8) reads the same hold (held()).
- Point 5: a hand line (sides_hand.json) on a miniature room decides its side through compose()'s hand_of(), as the land's; the frames'
  storeys read the same lines (side_frames.py). tests/test_side_miniature.py holds it on a made miniature.
Validation: census class (a) land_sides (tools/place_walls_census.py --miniatures, now on the side pass's own rule: a key's pieces on the
footprint for half or more, and an in-place room's own side carrying a piece over TALLEST x its scale) 462 findings / 177 miniatures on main's
bake -> 29 / 24 on the side-step preview; remainders named: 20 sides beside the footprint whose line stands on it under half (the rest of the
line runs away or its pieces fell), 8 sides of overlapping miniatures (2422, 2427, 2428: another in-place miniature's own sides standing in
road-to-the-hill's / east-road's / a-mill-yard's footprint), 1 tree room's canopy (98646 west). Pictures (preview, off screen): 3952, 3973
(no rock band or rim ring, terrain meets the street), 105509, 118156, 120597, 5443.
Next action: D4 (wall round every door): door_bare_side rose 124 -> 144 where the land's course along a miniature's side was its only wall.
Blockers / unverified: the grey plate with a model in the Fornost street (D0's class (d) note) is not a side piece and stays.

Capture rooms: 105509 118156 3973

## Verification 2026-11-26: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> Plates are still under miniatures, against point 2. At 3973 (Fornost) a grey rectangular plate with a model stands in the street (close; the fix's note says it stays). At 118156 the village miniatures to the south each sit on a flat pale-green square plate (play-north, overview), and the 118156 miniature itself is small with a pale stone slab, far short of 90% of its space. Fornost also shows thin dark straight lines on the cell lines and a heavy spray of debris, so the place does not read as seated. At 105509 the bank ring is gone, but a long straight ruin wall course runs north-south on a cell line east of the ruin and on past it (play-north, close bottom right). Point 3 says neighbours lay terrain, not sides, toward a miniature.

Look at: 3973 close: the grey plate in the street and the dark straight lines across the green. 118156 play-north/overview: the pale-green plates under the houses south of the room, and how much of its cell the 118156 miniature fills. 105509 play-north: the north-south wall east of the ruin. Is it the miniature's own enclosure, or a neighbour's side?

Pictures:
- <storage>/ticket-shots/2026-11-26-2004/FEAT.216/105509-play-north.png
- <storage>/ticket-shots/2026-11-26-2004/FEAT.216/105509-play-south.png
- <storage>/ticket-shots/2026-11-26-2004/FEAT.216/105509-overview.png
- <storage>/ticket-shots/2026-11-26-2004/FEAT.216/105509-close.png
- <storage>/ticket-shots/2026-11-26-2004/FEAT.216/118156-play-north.png
- <storage>/ticket-shots/2026-11-26-2004/FEAT.216/118156-play-south.png
- <storage>/ticket-shots/2026-11-26-2004/FEAT.216/118156-overview.png
- <storage>/ticket-shots/2026-11-26-2004/FEAT.216/118156-close.png
- <storage>/ticket-shots/2026-11-26-2004/FEAT.216/3973-play-north.png
- <storage>/ticket-shots/2026-11-26-2004/FEAT.216/3973-play-south.png
- <storage>/ticket-shots/2026-11-26-2004/FEAT.216/3973-overview.png
- <storage>/ticket-shots/2026-11-26-2004/FEAT.216/3973-close.png

Pipeline 2026-12-01 (ticket cleanup): branch fix/batch-d gone (2026-12-01); back to the open pool.

## Closed by the user, 2026-12-25

> Close

Source: in chat to Orga Small, 2026-12-25 (pasted cities and instances list). Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
