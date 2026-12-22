---
id: "MAPEDIT.30"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
legacy_id: "MAPEDIT.30"
owner: "unassigned"
closed: "2026-11-02"
---

# MAPEDIT.30 — Fornost: Ruins at the Wooden Wall (3934) filled with the land round it; miniatures filled with terrain, map-wide

## Request

Request: the user, 2026-10-15, with an in-game screenshot standing in Ruins at the Wooden Wall: "Another issue in
fnost area. This seems to be still a very general issue with miniatures being filled with terrain from around it."
The screenshot: the room a bare flat field of the land's ground texture, a large pale hill slope rising over its right
side, a few rubble props, no ruin floor; the miniature's own ground not seen.
Rooms / stable keys: Ruins at the Wooden Wall, MMapper #3934, server_id 13303058, room key `mume:13303058` (Fornost).
It is a member of the miniature `space:mume:13322210` (Fornost's western ruins, MAPEDIT.29; `data/overlays/spaces.json`
`spaces`, its `rooms` list; not under `patch:mume:1399634`, which is Moria). Its east neighbours in the miniature's
first column: 3933 West of the Wooden Gate (`mume:13322210`), 3935; outside the footprint, east: 116754 Isolated Rocky
Hill (HILLS, floor 11.97, cell 217,-27). North: 116725 Hilltop above a Pine Forest (MAPEDIT.29).
Expected result: the miniature's rooms are not covered by the land round it, here and in every miniature standing on
the land; the land rises past its edge, not over its rooms.

## Edit and acceptance

Batch / shared handoff: none (its own scope: a client rule, map-wide). Branch `miniature-land`, worktree
`.claude/worktrees/agent-ae2991484d204b4c0`.
Map identity: adra.xml (`/home/aza/mume/adra.xml`) for the census and the pictures; the user's map is nazgum-latest.mm2.
Authoring frame / displayed frame: the world frame (the land); the miniature's rooms are drawn in it at scale 1/11.
Cause: the land's heights are 2 texels a cell (a texel is half a cell, 8 units) and the land's shader reads them
between the texels' middles (`filter_linear`; `TerrainFacts.lands_between()`), LAND_UNDER (0.3) under that.
`LayoutLand.settled_heights()` lays a standing miniature's footprint texels at its level (0.05 under its lowest floor,
MAPEDIT.27) but a room of the world beside it keeps its own texels, so the one ring of texels outside the footprint
weighs on its outer half texel. At 3934 the footprint's east edge (x 216.5) lies between the texel middles 216.25 (the
miniature's, 10.6) and 216.75 (116754's, 12.0): the land drawn rose to 0.24 over 3934's floor (10.67), 0.24 over 3933's
and 0.32 over 3935's, 0.07 over 3936-3938; at the 1/11 scale that is the hill slope over the room. The earlier census
read the texels' middles only and said 0. Inside the Gate (13789, the room of MAPEDIT.27's own complaint) was still
covered by 2.24.
Edit (client rule, no layer entry): `LayoutLand.edge_caps()` (`src/map/layout_land.gd`), applied last in
`settled_heights()`: every texel whose middle lies within one texel outside a standing miniature's footprint, the
corners too, is capped at the footprint's level + LAND_UNDER (so the land drawn between the texels stands at the level
at most anywhere inside); the ring past it is eased down to the same cap by a share that wanders (`CAP_WANDER` over
`LayoutLand.wander()`), so the land rises from the level along a broken line. Under a room of the world a texel is let
down `ROOM_CAP_DROP` (3.0) at most, and only in the first ring: unbounded, the cap cut a pit up to 15.4 deep into the
cell of On the Slopes of a Rising Ridge (16435, MAPEDIT.13's room over the Great Gates; seen as a notch in the hilltop,
`after3/MAPEDIT.30-17903-play` against `after4/`), and broke world_surface_smoke's contract (the land under a room is
its floor) for 270 rooms. Where a room stands more than that over the miniature it is a cliff with the miniature at its
foot, and the land there still reaches a little over the edge rooms (named below). Never raised: a lower neighbour
keeps its land. Left alone: the texels of a claim that is no standing miniature's (a portal's footprint, whose ground eases
to the land). Discovery: an undiscovered miniature's caps are undone in the land shown (`SettledLand.shown_height()`,
`_caps`), as its footprint's levelling is. Adviser (Opus) consulted twice: cap `level + LAND_UNDER` (not `level`, nor a
looser edge-midpoint bound, which fails at the corners), Discovery by uncapped values; then, after the gate's
world_surface_smoke failure, bound the cap under rooms and narrow that contract rather than exempt it (it suggested
1.0-1.5; 1.5 left 13789 at +1.23 and 46 miniatures at cliffs, 3.0 leaves 13789 at +0.48 and 10 rooms).
world_surface_smoke now asserts: a room whose cell holds a capped texel lies no more than ROOM_CAP_DROP under its own
land (288 rooms on adra.xml); every other room as before.
Census (`tests/miniature_ground_smoke.gd`, `drawn_over()`: the land as drawn, bilinear, minus LAND_UNDER, on a lattice
1/32 cell over every standing miniature's footprint; adra.xml, 209 standing miniatures):

| tree | rooms the land drawn stands over | miniatures with land over their open ground |
|---|---|---|
| main e34f821eb | 114 rooms in 80 miniatures (worst 17787 +2.48, 16350 +4.18, 15121 +3.85, 13789 +2.24, 3934 +0.24) | 64 |
| the pending bake (worktree-agent-a912028c11e0dbb07, c405e381d) | 109 rooms in 79 miniatures (3934 +0.15) | 65 |
| this branch | 10 rooms in 10 miniatures, all beside a cliff (reported, not failed) | 0 (9 more beside a cliff) |

Reported, not failed: `enclosed:mume:4013152` (`KNOWN_OVER`), which the footprint of `cave:mume:4013152` (a portal,
its texels left alone) overlaps; `house:mume:12152538` (`KNOWN_OVER`, open ground +0.45), in whose footprint the world
room 108540 keeps its own land; and the 18 miniatures beside a room more than ROOM_CAP_DROP over their cap, of which
these rooms are still under the land drawn: 16350 gate:hand:great-gates +2.68 (open ground +7.47), 18530
perch:mume:10281973 +1.63, 15121 house:mume:12999277 +1.60, 17787 enclosed:mume:11187317 +0.98, 14141 space:14139
+0.49, 13789 space:mume:10514720 +0.48, 99973 enclosed:mume:8034761 +0.40, 108861 space:mume:12902659 +0.18, 619
perch:mume:11255100 +0.15, 17538 patch:mume:2527181 +0.12. Each is a layout case to look at by itself (the miniature's
level or placement against a cliff), not this rule.
Capped: 3169 texels, 768 lowered, at most 15.6 (open land, not a room's: house:mume:10360777); 139 by more than 2.
Undo: revert this branch's commits (the `edge_caps()` pass in `settled_heights()`, `SettledLand._caps`, the two
smokes); no layer entries.
Undo restores: the land drawn as on main (the census numbers above).
Dependencies / unresolved choices: MAPEDIT.27 (the footprint's levelling; its bake clears forest and water only and does
not fix this: measured above). Merges cleanly with the bake branch (`git merge-tree`).

## Result and handoff

Geometry acceptance: met headlessly but at the 10 cliff rooms above (census 114 -> 10, all at cliffs; Discovery
restores every capped texel; adra.xml).
Focused checks / batch quick gate: see the handoff below.
Found refresh: not needed for this change (no layer entry). MAPEDIT.29's own refresh is still owed (found.json keeps
the old one-cell footprint of space:mume:13322210).
Visual acceptance: pictures off screen (xvfb, Forward+ on the RTX 3060 Ti, the committed overlay, noon) in
`/home/aza/mume/captures-2026-10-15/miniature-land/`: `main/` and `main2/` (before, this branch's base), `before/` and
`before2/` (main), `after/`, `after2/` (earlier unbounded versions of this branch), `after4/` (this branch as committed). Views (world_capture `--view=`):
`MAPEDIT.30-3934-play:3934:orbit:0:0.7:6` (play framing at the miniature's scale), `-3934-east:3934:orbit:90:0.7:6`,
`-3934-mid:3934:orbit:0:0.9:20`, `-3934-eyes:3934:eyes:90`, `-3934-eyesN:3934:eyes:0`, `-3934-wide:3934:orbit:0:0.6:200`,
`-13789-play:13789:orbit:0:0.8:20`, `-13789-eyes:13789:eyes:0`, `-17787-play:17787:orbit:0:0.8:20`,
`-16350-wide:16350:orbit:0:0.6:150`, `-15121-wide:15121:orbit:0:0.6:120`.
Reading: 3934: the miniature's east edge, the rubble of the Wooden Wall along it, and 3934's own floor are in view
where the land rose over them (`-3934-east`, `-3934-play`); 116754's hill and its rock stand past the edge. Inside the Gate
(13789): the land wedge that buried the right half of the gate wall is gone; the wall stands whole, a low wedge of
land still at the ground's south-east corner (+0.48, a cliff case) (`after4/-13789-eyes`).
17787 (enclosed:mume:11187317): the paving's south-west corner, under a slope before, is in view. Looks wrong (not
this change's, exposed by it): where a room of the world stands beside a footprint its plate keeps a straight edge
along the cell line (`TerrainFacts.land_cells_round()` does not count a standing miniature's cells as open land to
ease towards): seen at 13789 north-east of the gate wall (`-13789-play`) and along 3934's east edge; before, the land
rising over the miniature hid it. Next step if wanted: let a room ease towards a standing miniature's cells (ground
edge code, a separate scope). Also seen: at the 1/11 scale the world's hills round a miniature (116725, 116754) still
loom large from inside it; that is their own height, not land over the rooms.
For the user: stand in Ruins at the Wooden Wall (3934) at play framing and look east and north; stand in Inside the
Gate (13789) and look north at the gate. Passes: the rooms' own floors and the Wooden Wall are seen, no land over them.
Branch / SHA / dirty paths: see the handoff below.
Status / next action / blockers: needs-verification (the user's look in the game).

### Handoff, 2026-10-16 (miniature-land)

Branch `miniature-land` (worktree `.claude/worktrees/agent-ae2991484d204b4c0`), on origin/main e34f821eb; the SHA is the
branch head that carries this record. Files: `src/map/layout_land.gd` (`edge_caps()`, `capped_height()`,
`ROOM_CAP_DROP`, `CAP_WANDER`), `bake/layout/settled_land.gd` (`_caps`, `shown_height()`), `tests/miniature_ground_smoke.gd`
(`drawn_over()`, `capped()`, `KNOWN_OVER`), `tests/world_surface_smoke.gd` (the narrowed contract), this record,
MAPEDIT.27's, `docs/visual-checks.md` J-MAPEDIT.30.
Quick gate (`--map=adra.xml`, named miniature_ground, world_surface, ground_edges, ledge, cliff_face, land_signatures,
ground_audit, elevation, bridges_ground): 10 of 12; red bridges_ground_smoke (113774, 118068: FIX.159, red on main)
and miniature_ground_smoke for house:mume:12152538's open ground, since listed in KNOWN_OVER and rerun alone: green.
Logs `/home/aza/mume/captures-2026-10-15/miniature-land/gate-2/`.
Merge with the bake branch worktree-agent-a912028c11e0dbb07: the code merges cleanly (layout_land.gd, settled_land.gd,
world_surface_smoke.gd: the bake touches layout_land.gd's room loop, map_layout.gd and world_surface_smoke's
LAID_CELLS and fall line; this change neither). The merge-tree check conflicts only in the records both append to:
MAPEDIT.27.md (keep both sections) and the generated TODO.md/index (`tools/task_index.py rebuild`). The rerun of
world_surface_smoke and miniature_ground_smoke after the last edits: green.
Next: the user's look (views above). Follow-ups not done: rooms easing towards a standing miniature's cells (the
straight plate edge); the ten cliff rooms one by one.

## Review 2026-11-02

The user's look (tools/verify_tickets.py review page): approve.
