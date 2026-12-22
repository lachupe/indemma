---
id: "MAPEDIT.80"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
legacy_id: "MAPEDIT.80"
owner: "unassigned"
closed: "2026-11-02"
---

# MAPEDIT.80 — Overgrown Rockslide (111364): the hidden "lichen" door north drawn as a loose block and a door frame; the rocks closing the south almost invisible

Request: the user, 2026-10-20 (screenshot at 111364, the Old Forest Road, Emyn-nu-Fuin): "This secret door to the north needs to go.
I mean the loose block, the 'door' and generally unrecognizable exits structure. The rocks to the south are also almost fully
invisible. It is not clear that the exit south is blocked."

Rooms / stable keys (MMapper adra.xml, x,y,z):
- 111364 Overgrown Rockslide, server_id 11360873, (587,-77,0), MOUNTAINS, DARK; exits north (DOOR, HIDDEN, doorname "lichen")
  -> 111367, east -> 111365, west -> 111363; no south exit.
- 111367 Dark, Rugged Slopes (587,-76): south -> 111364, west -> 111368.
- 111365 Steep Canyon in Emyn-nu-Fuin (588,-77); 111363 Bluff beneath the Trees (586,-77).

The words (111364): "the rockslide seems to have originated from the north, where the mountains climb yet higher still" ...
"a thick layer of light-green lichen covers every surface of each individual stone and drapes lazily from various rocky overhangs in
thick curtains". The hidden way north is behind a lichen curtain on the rocks, not a built door.

Found (2026-10-20, nothing changed): data/world/surface.json gives 111364 a rock plate (f 11.227, class rock) with
`edge: ["north"]`, `edge_content` ["north"] and borders "XXRX". Nothing on our side marks the south as closed in a readable way.

Wanted:
1. North: no door piece, no frame, no loose block standing in the open. The way north reads as the rockslide rising to the north with
   a hanging lichen curtain over a dark gap in the rocks (the hidden door; cf. the waterfall rule: no door piece, a dark opening).
   Find what draws the loose block and the frame (door kit for HIDDEN doors? an edge-content piece?) and whether other hidden
   natural doors (lichen, bushes, rocks, roots) get the same piece; report the count before changing the rule map-wide.
2. South: the closed side must read as closed: the rockslide's boulders / a rock face visible against the dark ground at the play
   camera, not dark-on-dark shapes. East and west stay open as they are.

Acceptance: at 111364 in play mode (DARK room, default camera) the north opening, the east and west ways and the closed south are
told apart at a glance; mgoto 111367 and back walks through the lichen opening.

**2026-10-24 audit:** covered by FEAT.91 package 18 (hidden exits) and 10 (closed south); count hidden natural doors first.

**2026-10-25, FEAT.91 package 18 (branch feat91/18-openings, not landed):** item 1 built by rule, not by hand. The loose block was the
growth door's screen (RoomDoors/GrowthDoorway: "lichen" is a growth name). Count first: 220 hidden natural doors on the map, 15 of
them cover (9 loose rocks, 6 a curtain of lichen, moss, ivy, creepers), 205 with a leaf of their own (179 growth, 21 rock, 5 ground).
The rule is built for the 15 (BarrierOpening.cover_of()): no leaf, no frame, no loose block; a dark lumpy gap across the line
between big rocks, under a lip of rock hung with lichen strands (BarrierOpening.build_hidden()). Captures before/after in
storage/tmp/feat91-18/pairs/lichen-111364n.jpg. Item 2 (the closed south readable in the dark) is package 10's; the play-mode look
and the walk through to 111367 are not checked here.

**2026-10-25, package 18 round 2 (the user: "why the whole bush line disappeared?"):** round one dropped the growth's flanks round
the door. Now the growth stands as before (GrowthDoorway.build_flanks()) and the lichen door hides in it: a screen of rocks hung
with lichen across the gap, reading as the overgrown rockslide, its halves parting when the door opens (BarrierOpening
hang_rock_screen() "curtain"). No dark gap. Eye-level before/after: storage/tmp/feat91-18/r2/pairs/lichen-111364n.jpg.

**2026-10-27, item 2 and the check of item 1 (branch claude/mapedit-80-105-33, the coordinator's overnight batch with MAPEDIT.105 and 33):**
item 1 is on main (FEAT.91 package 18 round 2, landed 3533a3078): from 111364 facing north, eye level, the gap is a screen of rocks
hung with lichen strands between big boulders, labelled "lichen"; no loose block, no frame (capture r80-side-north, before = after).
Item 2: data/overlays/readings.json, hand entry mume:11360873: south `boundaries` rock with `side_kinds` scree, `height` high, from the
words "Untold numbers of jumbled boulders have come to rest in the remnants of a great rockslide" (the side table had drawn the south as
the dark "mountain" band). Eye level facing south the side is now a heap of boulders two and three deep (r80-side-south, before: one row
of four). From above (r80-orbitS/N, the room is DARK in Emyn-nu-Fuin's forest) the south band still reads dim against the dark ground;
the play camera's darkness is the lighting's, not the side's. Not checked: the walk 111367 and back through the lichen opening (no
headless walk run). East and west untouched. No layout change, no arrow change (census before/after: 111364's ways unchanged).
Undo: drop the entry mume:11360873 from data/overlays/readings.json. Found refresh / bake: not needed for the entry to be read at load;
if the release bake's side table (data/sides/side_kinds.json) is to show scree too, the next release bake picks it up.
Visual status: needs-verification. Pictures: https://claude.ai/artifact/CjiYgokSA3M7t8HriCkBv9
Open question (for the user): is the boulder heap enough at the play camera in the dark, or should the south also get a lighter rock
(the rockslide's grey stone) to stand out against the dark forest floor? Recommended: look in the game first.

## Review 2026-11-02

The user's look (tools/verify_tickets.py review page): approve.
