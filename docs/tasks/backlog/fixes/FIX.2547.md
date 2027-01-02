---
id: "FIX.2547"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
---

# FIX.2547 — The meadow of the Calacirian ends in a bare pale wall standing in the sea
## Goal and scope

Outcome: the land at the Calacirian meets the sea as the words have it, not as a bare wall.

## Evidence 2027-01-02

Capture rooms: 1831

Request: FIX.2533, "1831: bare pale wall slab stands in the sea".
Seen in the picture of 1831: the meadow's south side falls straight from the floor to the sea in one pale undressed face, beside the causeway. space:valinor has its sea at -10.4 and the meadow about ten units over it, with no ground between; the face is the land's step between a ROOM and a WATER point.
Words of 1831: "The Calacirian is the head of the deep ravine delved in ages past to allow the light of the Two Trees to shine upon Eldamar."
Not settled: whether the coast of Valinor should have land south of the meadow (frame_coast, a hand row) or the face should be dressed as a cliff. The first follows the words of a ravine.

## Acceptance

- From above at 1831 no bare flat face stands in the sea.

## Validation

One view of 1831 from above after the bake.

## Decision of the user, 2027-01-02

Asked: "What should replace the bare pale wall in the sea at 1831?" The user's answer, relayed by the lead session: "Natural sea cliff. Dress the drop as natural rock; the meadow's shape stays as it is".

## Work, 2027-01-02 (bugs-rock)

Cause: no side of the meadow was on the sea's hand list, so the land's own step to the sea stood undressed. Branch fix/rock-sea-cliff-0102 @ fa6e3dbe3b, cut from mapedit/rock-bake-0102 @ 518ecc0f6b; needs the bake. Seven sides join data/overlays/sea_sides_hand.json as sea_cliff: 1831 north, west, south; 1829, 1830, 1816, 1815 north. On each the land steps down right at the room's edge, where the cliff face hangs. A cliff top no longer counts as a sea front of its frame (side_records/boundary.py): without that the list would have raised Valinor's sea from -10.4 to -1.2. Proof: frame_land run with and without, the land and water of all 617 frames byte-identical. Cliff faces meeting at a corner share their end column (sea_cliffs.gd). Checks: test_sea_cliff_no_waterfront.py, side_kinds_smoke (not run yet). Same pale face, not changed, not the meadow: the strand 1782 to 1789, the south shore 1818, 1820, 1822, and the walls of Tirion and Alqualonde. Owed after the bake: 1831 from above and from the causeway at eye level.

## Review, 2027-01-02

An independent review of fa6e3dbe3b found no code fault and holds the landing for the proof: side_kinds_smoke green and, after the bake, 1831 from above with no land face showing through. Branch now @ a632cb7d73. The pale slab is the land's own face in the chalk family; the cliff is drawn in the cliff rock's tone when heights.json has no chalk face for the room. 1815 and 1816 name a low stone wall along the coast: nothing distinct was drawn for it on their north sides before, and the cliff's edge rocks stand there now; 1815's south side keeps its course.

## Before and after the landing, 2027-01-02

Agreed with the reviewer. Before: side_kinds_smoke green, and the cover measurement (job rock-cliff, storage/topics/bugfix-0102/rock/cover.gd) with no bare face left on the seven sides and the two western corners of 1831, seen straight on, aslant and from above. After the bake, named as remaining in the verdict so the ticket stays open: all seven sides hold sea_cliff in the bake and the smoke looks at both corners of 1831; 1831 from above and from the causeway at eye level, with tone and the meeting at grass and water. Left as a note by the lead, not built: the low stone wall 1815 and 1816 name along the coast.

## Decision of the user on the rest of the coast, 2027-01-02

Asked: "What should the rest of the Valinor coast get instead of the bare pale wall?" The user's answer, relayed by the lead session: "Cliffs, strand later. Cliffs on the south shore now; the strand waits until its words are read".

## South shore added, 2027-01-02

Branch fix/rock-sea-cliff-0102 @ 783fc94972. Three more sides join the hand list: 1818 south, 1820 west and south. No way leaves through them. Words: 1818 and 1820 name nothing against a cliff; 1821 beside them speaks of "sheer shores" and "cliffs". Left out: 1822, whose words say "This narrow strand before the mountains of Aman"; its land also steps down half a cell beyond its west side, not at the room. Land and water of all 617 frames again byte-identical. The cover measurement covers the three sides and the corner of 1820; the pictures owed after the bake include 1818 and 1820.

## Review of the south shore sides, 2027-01-02

Reviewer, read-only @ 783fc94972: 1818 south and 1820 west and south accepted, 1822 rightly left out, land run confirmed. Still HOLD until side_kinds_smoke is green and the cover measurement shows no bare face on all ten sides and the corners, the concave corner of 1818 and 1820 included. Remaining after the bake: all ten sides hold sea_cliff and the smoke prints no NOT LOOKED AT; pictures of 1831 from above and from the causeway, of the corner of 1818 and 1820, and of the east end of 1820 south, where the cliff runs into lower dry land beside 1822.

## Words of every listed side, 2027-01-02

Asked by the lead after the strand reading: does the stony beach of 1815 contradict the cliff on its north side? All seven listed rooms read again in full, with exits and coordinates (y grows north). The coastal side of 1815 is the south. Quoted: "At the head of the bay, the river spills out in to the waters of the sea"; "a white path weaves along, its coastal side screened by a low stone wall. Beyond the wall, the pebbles of the stony beach lie strewn amongst rocky outcroppings, while shallow tidal pools team with green seaweed and pink shells." From the map: 1815 (18,-93) lies between 1816 to the west and 1790 "The Northern Shores of the Bay of Eldamar" to the east; the bridge 1817 spans the river at (17,-94), one cell south-west, and the far shore is 1819 at (18,-95), two cells south. River mouth and bay are the cell between, south of 1815. The wall and the beach belong to that side, which is not on the cliff list. 1815 north stays. Per listed side: - 1815 north: nothing said. The beach is the south side, as above. - 1816 north: nothing said. "at this juncture a low stone wall starts, following the path along the coast"; the juncture is with the bridge, which leaves south, and the river lies south. - 1830 north: no shore named. "In the cleft of the Pelori"; "its white waters froth and bubble as it tumbles by way of silver stairs down to the Sea", of the river. - 1829 north: no shore named. "Between the sheer glassy sides of the Pelori". - 1831 north, west, south: no shore named. "the head of the deep ravine". - 1818 south: nothing said. "The river is marked by willow and low birch", of the river on its north side. - 1820 west, south: nothing said of these sides. "This coast of the bay is marked by inland meres surrounded by a multitude of reeded beds"; the bay lies north-east, by 1819 and 1821. No listed side has beach, pebbles, strand or tidal pools in its words, so the list stays at ten sides and the measurement as it is. But the words put no sea on any of these ten sides either: it is land, or the walls of the pass. That the model has sea there is the fault of FIX.2564. The cliffs dress that sea until a coast is stated, by the user's decision.

## Review of the words of 1815, 2027-01-02

The reviewer read the rooms independently and tested the opposite reading: 1815 north and 1816 north stay on the list, no other listed side is contradicted. The coastal side of 1815 is the south: its river forms "the waters of Shadowmere" and 1819, two cells south, is "The Shores of Shadowmere". So the low wall belongs to the south too, and nothing is lost on the north; this replaces the earlier note on a lost low wall. Not checked: whether 1815 south shows its wall and stony beach; that belongs with FIX.2564. HOLD stands until the numbers.

## Decision of the user on the coast, 2027-01-02

The user, in answer to "How should Valinor's coast be built?", relayed by the lead session: "Follow the words. Beach in the east, mountains in the west; your cliffs stay until that is built". The ten cliffs go on unchanged until FIX.2564 replaces them.

## Merged onto the bake pack, 2027-01-02

fix/rock-sea-cliff-0102 @ bab4fa9a29 holds integration/bugfix-bake-0102 @ e0d97a02b1. readings_sides.json made again: with the pack's own hand list the generator gives the pack's file byte for byte, with ours only the ten cliff sides are added. Land and water of all 628 frames of the landed world identical with and without the cliffs (the pack changed frame_land.py, so this was run again). test_side_pieces, test_hand_layers, test_overlay_check: 225 OK; test_side_compose, test_side_provenance, test_readings_sides, test_sea_cliff_no_waterfront OK. Nothing in Godot yet.

## Cliff depth and ends, 2027-01-02

The cover measurement found two faults in the drawn cliff, both fixed on fix/rock-sea-cliff-0102 (07ab7069f5), not yet measured again. 1: in space:valinor the cliff asked the layout for the sea, which has no level on the meadow's storey, and ended 3 under the grass; the water is drawn at -10.4. It now takes the level from the land file that draws the water. 2: the end columns were shifted up to 0.15 along the side and could leave a slit of bare wall beside a neighbour; they now stand on the seam. Still bare beside the new cliffs and not part of this ticket: 1789 west and 1822 west and south (the strand, FIX.2564) and 1828 west (a city side of Tirion); all three belong in the pictures after the bake.
