---
id: "MAPEDIT.29"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
legacy_id: "MAPEDIT.29"
owner: "unassigned"
closed: "2026-11-02"
---

# MAPEDIT.29 — Fornost's western ruins miniature (space:mume:13322210) partly covered by the hill on its north side (116725)
## Request

Request: the user (TODO list, 2026-10-14): "The small zone west of fornost, miniature, is partially covered by the
hill on the north side."
Rooms / stable keys: the miniature `space:mume:13322210` (display "miniature", origin hand; 52 rooms, Fornost's
western ruins outside the palisade: West of the Wooden Gate 3933 (server 13322210), Ruined King's Road 3937/3940/3943,
Among the Ruins 3948, At the Old Fountain 3953, A Decaying Road 3960, Among the Trees 3959, At the Breach in the Wall
3958, Forest outside the Breach 3983; members 3933-3944, 3947-3980, 3983-3985, 4035, 116756 Field under Grey Peaks
(server 6879150), 116769 Grassy Field near Fornost (server 5705338)). Its footprint is the one cell [216,-27,0], anchored
east of 116704 Aged Pine Forest (server 851682, FOREST, 215,-27) toward 5705338.
The hill: directly north of the footprint (north is +y here; 116641 at 217,-30 exits north to 116642 at 217,-29),
116725 Hilltop above a Pine Forest (server 9087847, HILLS, 216,-26), reading: elevation peak, ridge, landform summit,
drops south/east/west "--" ("Precipitous drops frame this hilltop", `data/world/readings/road-to-fornost.jsonl.gz`).
Neighbours: 116724 Northern Hills (server 283085, HILLS, 216,-25), 116705 Thin Pine Forest (server 1760201, 215,-26),
116706 Narrow Peak above a Forest (server 6528738, HILLS, 214,-26; anchors `cave:mume:6528738`). Fornost itself is
`patch:mume:1685212` at [218,-28]. (116642 Stony Hill near Fornost is southeast of the miniature, not this hill.)
Expected result: the whole miniature is visible; the hill's land and south face stop at the miniature's north edge
and do not lean over or into its rooms.

Small compatible requests share one batch owner/worktree and validation report;
follow the batch workflow in `docs/agent-workflow.md`.

### User answer, 2026-10-15

"There is room to the north of it, its borders or sides creep into the 'room' taken by the miniature." So it is the
north neighbour's (116725 Hilltop above a Pine Forest) sides/borders reaching into the footprint cell, not trees.
Question from the user: "may be the miniature could take more space? there are 2 more rooms free to the south of
this one." Proposal: grow the footprint of space:mume:13322210 from the single cell [216,-27] to three cells
southward, if those two MMapper cells are really empty (no room, no road through them): a hand footprint edit
with provenance; the larger footprint also moves the miniature away from the hill's edge.

## Edit and acceptance

Batch / shared handoff: none yet
Map identity: the user's map `nazgum-latest.mm2` (29991 rooms) in the 2026-10-14 session
Authoring frame / displayed frame: footprint [216,-27] in the world frame; the miniature's own frame inside it
Edit / owned layer entries: not chosen. Definition in `data/overlays/spaces.json` (~line 4022) and
`data/overlays/found.json:1355`; slot made by arrow census A077 (2026-10-10, "slot miniature ... in 1 free cell", removed
arrows 116704 east->116769 and 116769 west->116704; undo via `tools/place_by_hand/arrows.json` lines tagged arrow:A077).
Likely cause (inferred from code; not seen): in `src/map/layout_land.gd` `settled_heights()` (431-559, constants
589-602) the footprint is levelled under the miniature's lowest floor with a one-cell ease ring (MINIATURE_RING 1.0,
MINIATURE_WANDER 0.3), but a texel held by a non-member world room keeps its baked land "inside the footprint too"
(:518-520) and a stamped room's floor/ring beats any footprint (:536-542). So 116725's baked peak keeps full height to
the footprint edge and into it. The hill's face/skirt is built by the higher room (`src/runtime/rooms/soil_skirt.gd`,
`TerrainFacts.edge_reach()`) and with the south "--" drop can lean over a footprint only a fraction of a cell deep;
the miniature's own rooms skip cliff facts (`not view.miniature`, ~:160). The bake may also not yet clear under this
footprint (MAPEDIT.27: `tools/world_bake.py clear_footprint_classes()` waits for the next bake).
Candidate edits: a hand exception letting the miniature's footprint ring win over 116725 on its north side, or moving
the slot/anchor one cell away from the peak; the bake-side clearing belongs to MAPEDIT.27.
Undo: per-ticket inverse of whichever entry is chosen
Undo restores: today's footprint and land
Dependencies / unresolved choices: MAPEDIT.27 (land under miniatures; bake pending). Question for the user: is it the
hill's slope/face over the north rooms (3933 side) that covers it, or the hilltop's trees/rock? A named view would
settle it.

Check direction first, then passages, overlaps, frame crossings and miniature
entrances. Keep the source grid separate from float layout, compare arrows and
exemptions before/after, and do not overwrite the game's live overlay. One named
place may be a hand exception; new heuristics/contracts or rebakes are separate scope.

## Result and handoff

Batch / shared handoff: night/mapedits (MAPEDIT.29, 23, 7, 18, 11, 6, 13, 19, 10), 2026-10-15
Checked first (adra.xml and the layout, `tools/geo.gd query box 215 -29 217 -26`): of the cells south of the
footprint (216,-27), (216,-28) is free in the layout (its MMapper room, 116655 Farmhouse, is a member of
house:mume:519189, drawn at its anchor 116657), but (216,-29) holds 116659 Reedy Plains near a Hill (FIELD, a world
room). The second free cell the user saw is (217,-28) (116656, the same house's), south-east: it cannot join a
rectangle with (216,-27) because (217,-27) is 116754 Isolated Rocky Hill. No road or exit runs through (216,-28).
Edit (one hand entry, `data/overlays/spaces.json` `space:mume:13322210`, mirrored in its spec
`tools/place_by_hand/arrows.json` `space:map:3933` so a re-apply keeps it): `"footprint": {"at": [16.0, -11.0],
"size": [16.0, 26.0]}` (was the fitted cell, at [16, 0], size [16, 16]): the footprint takes (216,-27) and (216,-28),
its north edge set back 6 units (0.375 cell) from 116725's south side, so the hill's face and cliff toe (at most 5
units out, TerrainFacts.CLIFF_TOE) fall on the eased strip, not on the miniature's rooms; the rooms stretch north-south
to fill it (scale 1/11 by width, stretch about 2). The evidence sentence names MAPEDIT.29 and the undo.
Undo: drop the `footprint` line and the MAPEDIT.29 sentence of the evidence in both files.
Undo restores: the one fitted cell and today's land.
Not done: the hill's own sides/skirt code (src/ground, FIX.178's, off limits tonight) is unchanged; if the hill's
face still reaches the rooms, the next step is there, not in the footprint.
Geometry acceptance: big_places_smoke's new MAPEDIT.29 check (footprint takes (216,-27) and (216,-28), its north edge
0.375 clear of 116725, no overlap with 116725/116754/116659/116704; no layout warnings): ok in development; batch gate below.
Found refresh: required (found.json:1355 keeps "footprint": [[216, -27, 0]] for this space); the integrator's one
refresh after landing.
Visual acceptance: not inspected. For the user: stand in Aged Pine Forest (116704, 215,-27) and in Hilltop above a Pine
Forest (116725, 216,-26) and look at the miniature east/south: the whole miniature visible, the hill's face stopping
short of its north rooms (the entrance Grassy Field near Fornost, 116769, and West of the Wooden Gate, 3933), the
miniature now two cells long north-south.
Status then: needs-verification.

### 2026-10-15 eye-mapedits (batch eye-mapedits: MAPEDIT.4, 7, 12, 13, 16, 20, 21, 24, 25, 26, 28, 29; branch worktree-agent-afc6248a43e31adb1)

Off-screen pictures (xvfb, Forward+ on the RTX 3060 Ti, the user's overlay as committed, noon) in /home/aza/mume/captures-2026-10-15/eye/; the user's checklist is docs/visual-checks.md, section J, entry J-MAPEDIT.29.
Pictures: MAPEDIT.29-116704-play, -116704-eyes, -116725-play, -116725-wide, -116769-play, -116769-low.
Reading: the user's complaint looks fixed: the hill's (116725) slope stops at the miniature's north edge and every room of the miniature is in view, now two cells long. Looks wrong (land, MAPEDIT.27's bake): the hill is cut off along the footprint's straight north edge; the footprint is a plate with straight sides; on the hill's south face a sandy patch meets the grass along a straight line (-116769-low, -116704-eyes). The found refresh this record owes is still owed.
Status then: needs-verification. No edit; undo: none.

## Review 2026-11-02

The user's look (tools/verify_tickets.py review page): approve.
