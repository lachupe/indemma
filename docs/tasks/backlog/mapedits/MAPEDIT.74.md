---
id: "MAPEDIT.74"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
legacy_id: "MAPEDIT.74"
owner: "unassigned"
closed: "2026-11-02"
---

# MAPEDIT.74 — The Waterfall Path (8278 north): its portal across the valley, 111100 dislocated, 8470/8471 not one west of 8469

Request: the user, 2026-10-19 (the look at the planes-and-faces prototype, round 5c, at 8278 Crossing of the Paths): "What does not
look good is this instance 1n of current room. a) it has to be on this side of the valley, not the far one. 111100 is dislocated.
Probably it's own instance, entrance should be right 1e of 8464. 8470 is probably also its own instance is also dislocated together
with the room 1s of it. has to be exactly one west of 8469"
Rooms / stable keys: 8278 mume:1602759 (the anchor, north side); the instance path:hand:waterfall-path (MAPEDIT.52 C, MAPEDIT.55 L9):
8466 mume:11439557, 8464 mume:2547805, 8467 mume:5553256, 8469 mume:14209402, 8470 mume:12902546, 8471 mume:4003165, 8463
mume:1444696, 8468 mume:13560506; 111100 mume:6226422 Entrance to a Cave (TUNNEL, MMapper 460,-54, west 8464, east 111102)
Found (2026-10-19, laptop session, data only, nothing changed yet):
- the portal: 8278 has a hand position at 458,-53 (MAPEDIT.36's "two north", MMapper 458,-55); the space's anchor is 8278's north
  side, so the portal stands at 458,-52, across RV.1 (rivers_hand.json, "along the south of row -52"): the far side of the valley;
- 8470/8471: inside the instance 8469 has a hand position 456,-54 (MMapper 455,-53), while 8470 and 8471 keep 454,-53 and 454,-54:
  8470 stands two west and one north of 8469, not one west (exits: 8469 west 8470, 8470 south 8471);
- 111100 is in no space: it stays in the world frame at 460,-54 while its west neighbour 8464 is inside the waterfall instance;
  the cave behind it (111102 ...) is to be walked out before it is made an instance.
Expected result: the portal on 8278's side of the valley; 8470 exactly one west of 8469 and 8471 one south of 8470, inside the
instance; 111100 (with the cave behind it) its own instance whose entrance is directly east of 8464, inside the waterfall instance.
Edit / owned layer entries: data/overlays/spaces.json (positions of 8469/8470/8471 in the waterfall path; a new space for 111100's
cave; the waterfall path's anchor or portal place)
Dependencies / unresolved choices: whether the portal moves by a different anchor side/room, a portal footprint, or by undoing
MAPEDIT.36's move of 8278; whether 8469 keeps 456,-54 (then 8470 455,-54, 8471 455,-55) or goes back to MMapper's 455,-53.
Applied (2026-10-20, with MAPEDIT.75; the user away, "Finish mapediting tasks"):
- 8469/8470/8471: their hand lines in the Waterfall Path's frame dropped (MAPEDIT.75 had also lowered them by a cell, wrongly:
  their frame is the instance's, not the world's); at MMapper's cells the instance's layout stands 8469 and 8470 side by side
  (8470 exactly one west of 8469), 8471 one south of 8470, on the storey over Bottom of the Waterfall;
- 111100's cave (cave:mume:2547805, Entrance to a Cave 111100, Inside the Smelly Cave 111102, Back of the Smelly Cave 111103): an
  instance by hand (display portal), its entrance on 8464's east side inside the Waterfall Path; its rooms at MMapper's cells
  (111100 right east of 8464);
- the portal across the valley: not changed by hand; MAPEDIT.75 put the High Pass island (8278 with it) 1 north instead of 2, so
  the portal on 8278's north side now stands south of RV.1's row (y -52): to be checked by the user's look.
place_by_hand check: 8470 one west of 8469, 111100 one east of 8464.
Status / next action / blockers: needs the user's look (the portal's side of the valley).
Undo: the record only.

## Round 2 (2026-10-25): the rooms back in the world north of 8278

Request, the user, 2026-10-25, verbatim:
"Mapedit 74. It's okay, but it seems there is more space to the north now
So. 8466, 8467 and 8464 can take their place in the world. Right north of 8278
8463 probably too. May be squeezed in, may full size. May be keep it as an instance.
111100 should stay its own instance. its a cave
8469 and 8470 probably can also be added to the world, right in proper spots. Preferably with a waterfall below
8471 may be an instance."

Undoes part of [MAPEDIT.52](MAPEDIT.52.md) C (which made 8464-8471 the instance `space:the-waterfall-path`, MAPEDIT.55 L9 added
8463 and 8468). `space:the-cliff-trail` (MAPEDIT.52 A) is not touched.

Free space, checked first (`geo.gd --shipped query box 450 -56 462 -49`): 8278 stands at 458,-54 (MAPEDIT.75 moved the High Pass
island 1 north); the block north of it (Shady Place 458,-51, the lake 8487 at 452,-51 by MAPEDIT.45, the trails of row -51) stands
two north. Rows -53 and -52 from 453 to 461 held no room: only the Waterfall Path's Portal footprint (found.json, 457..460 x -53..-52)
and RV.1's course along y -52.25. No Pandora leftover there (the box's rooms are hand or MMapper placed).

| cell | was there | is there now |
|---|---|---|
| 457,-53 | nothing (Portal footprint of the Waterfall Path) | 8467 Bottom of the Waterfall, world, full size |
| 458,-53 | nothing (Portal footprint; the Portal at 458.5,-52.5) | 8466 Perilous Path, world, directly north of 8278 |
| 459,-53 | nothing (Portal footprint) | 8464 On the Side of a Mountain, world |
| 460,-53 | nothing (Portal footprint) | the Smelly Cave instance's Portal (111100, `space:entrance-to-a-cave`, front 8464 east) |
| 458,-52 | nothing (Portal footprint; RV.1) | 8463 A Deep Valley, world, full size |
| 457,-52 | nothing (Portal footprint; RV.1) | 8469 Above a Waterfall, world; Under the Waterfall's hidden Portal at 457,-52.4 |
| 456,-52 | nothing (RV.1) | 8470 A Sparkling Spring, world, one west of 8469 |
| 456,-53 | nothing | Tunnel through a Mountain's Portal (8471, front 8470 south) |
| 455,-52 / 455,-53 | nothing (RV.1 / nothing) | nothing (RV.1 passes) |
| 458,-54 | 8278 Crossing of the Paths | unchanged |
| 452,-51 | 8487 A Mountain Lake (MAPEDIT.45) | unchanged |

Against the words: "8466, 8467 and 8464 ... their place in the world. Right north of 8278": 8466 at 458,-53 over 8278's 458,-54,
8467 west and 8464 east of it as in MMapper. "8463 probably too ... may full size": 8463 full size in the world north of 8466 (MMapper's
place relative to 8466); the cell was free, so neither a squeeze nor an instance. "111100 should stay its own instance. its a cave":
unchanged, its Portal now on 8464's world east side. "8469 and 8470 ... right in proper spots. Preferably with a waterfall below":
8469 directly north of 8467 (8467's way up meets it across their side; MMapper's 455,-53 is two cells from 8467, where the way
could not meet), 8470 exactly one west of 8469 (round 1's words), the water falling from 8469 south into 8467. "8471 may be an
instance": its own instance, Portal on 8470's south side, its way south out to 8274 (454,-54).

Choices: 8463 in the world at full size (free cell). 8468 Under the Waterfall (INDOORS, entered by 8469's way down) its own instance
`space:under-the-waterfall` with no Portal drawn (look none, at 457,-52.4 just inside 8469's south side), the fall's dark opening
behind its curtain the only hint, as MAPEDIT.25's Rushing Torrent; not the waterfall's own space, which would draw an indoor room in
the open beside the falls.

The waterfall: no new prop. readings.json hand `waterfall` entries (8469 top, side south; 8467 foot, side north; behind opening), drawn
by src/runtime/world/waterfalls.gd where neither room is water, in the stream's channel painted across their side: RV.1 (rivers_hand.json) now
runs past the spring 8470 and 8469, over that side into the pool of 8467, and on east along the north of 8466 and 8464 to where it
sinks. The bake's FIX.267 falls stage (water_bake.real_fall()) counts falls between rooms of water only; a hand course's steps are
not named falls there, so the curtain stands by the client's waterfall node and the channel, both after a bake. The drop comes from
8467's way up to 8469 (exits win; no height statement added).

Edit / owned layer entries: data/overlays/layout_hand.json (6 world positions; `space:the-waterfall-path` rejected; two new spaces),
data/overlays/readings.json (2 waterfall entries), data/overlays/rivers_hand.json (RV.1 points); spec
tools/place_by_hand/mapedit74_waterfall.json (applied with --force over the layout-batch entry of the Waterfall Path).
Undo: git revert of the commit; or drop the spec's tagged lines (`mapedit74-waterfall`) and the readings entries, and RV.1's `was` in
its reason.
place_by_hand check: the only exits that "do not meet" are the ways up 8467-8469 and 8463-8466 between neighbouring outdoor cells (a
climb, no storeys outdoors), 8464 north to 8463 (diagonal, as in MMapper) and the instances' own (Portals).
Found refresh: needed (found.json still holds the Waterfall Path with its 4x2 Portal footprint and the cave's frame at 460,-54; the
hand rejection already turns it down). Release bake: needed for the land, RV.1's new course, the channel and so the curtain.
Captures (off screen, before the bake): storage/tmp/mapedit-74/{before,after}-{above,eyes}.png.
Status / next action: needs a found refresh and a bake, then the user's look.

## Review 2026-11-02

The user's look (tools/verify_tickets.py review page): approve.
