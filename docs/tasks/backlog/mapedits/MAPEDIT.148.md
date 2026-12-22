---
id: "MAPEDIT.148"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
legacy_id: "MAPEDIT.148"
owner: "unassigned"
closed: "2026-10-26"
---

# MAPEDIT.148 — Moria's West-gate: a flat granite wall of the mountain with the Doors' drawing, no grey box

## Request

Request: the user, 2026-10-26, playing main near Icy Trail #14959: "The west gate is quite ugly right now. Can we replace the
grey piece with an actual wall, preferably grey mountain rock granite and then this exact wall should be flat and then place
the drawing onto the about as big part of the wall?"
Rooms / stable keys: Under a Grey Stone Cliff 14967, its east side (the hidden door into Moria, `door_looks` east "inlay",
MAPEDIT.77 c in `tools/place_by_hand/mapedit77_festering_lake.json`); the cliff over it, Top of Moria Walls 14963.
Expected result: no free-standing grey box; the cliff at the gate a flat sheer stretch of grey granite, a wall of the mountain,
going over into the rock round it at its edges; the Doors' drawing on that flat at about its old size.

## Edit and acceptance

Batch / shared handoff: alone (branch `claude/west-gate-granite`).
Map identity: adra-2026-09-20-9c10a6c6; no layout or overlay entry changes.
Edit / owned layer entries: none. The grey piece was InlayDoor's slab (`src/runtime/rooms/inlay_door.gd`, three 9 x 8.5 x 3 grey
boxes round the opening, standing at the side in front of the land's cliff), drawn for the inlay look only (the one place
using it is this gate), so the hand exception is the look itself: InlayDoor now sets the face back to the foot of the land's
cliff behind the side (ModelFooting.wall_foot(), as inset ways in, MAPEDIT.90), one unit in front of it, and builds one
mesh: flat over 9 x 8.5 round the opening, running 4.1 further each side and up to just under the land's top (at most 18),
its sides and top falling back into the cliff along a wandering edge; the land's own rock picture (RockMass.shared_material),
granite grey (0.72, 0.72, 0.70) in the flat going over into the land's rock tone at the rim (vertex colours). The leaves, the
recess and the drawing (our own line design, its strokes unchanged, same size) are as before, in granite.
Undo: revert the commit (the look only; no data entry). The inlay entry of MAPEDIT.77 c stays.
Dependencies / unresolved choices: none. Not done: the glow trigger (friend / moonlight), as before.

## Result and handoff

Geometry acceptance: met in off-screen captures (no box; granite face at the back of the notch, edges into the brown cliff,
no shelf seen from above; the opening's floor meets the land).
Focused checks / batch quick gate: inlay_door_smoke (face reach, flat, facing, fall back, opening left out); gate below.
Found refresh: not needed (no layer, bake or found change); no release bake needed (drawn when the room is built).
Visual acceptance: the user accepted the off-screen before/after page, 2026-10-26 ("Looks great"); picture page (orbit over 14967 at bearing 90 standing in
for the user's view: the 14959 orbit renders black in captures, its camera 99 up; front orbit; eyes facing east; a side view).
Branch / SHA / dirty paths: see the hand-back.
Status / next action / blockers: done (the user, 2026-10-26: "Looks great").
