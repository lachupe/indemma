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
