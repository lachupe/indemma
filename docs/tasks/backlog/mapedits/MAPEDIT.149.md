---
id: "MAPEDIT.149"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
legacy_id: "MAPEDIT.149"
owner: "unassigned"
closed: "2026-10-26"
---

# MAPEDIT.149 — The mountain south of the Redhorn Pass greys toward Moria's West-gate: the gate's granite at the gate

## Request

Request: the user, 2026-10-26, after MAPEDIT.148 (the West-gate's granite wall): "take care of the colour of the mountain south of
redhorn pass, make it gradually more like the gate colour and mountains side close to the gate exactly like the gate".
Rooms / stable keys: the mountain Moria is hidden in (the hand's summit LH.2 at 365, -159.5, no rooms in it); round it the gate
14967, the Top of Moria Walls 14963/14968/14969, Icy Trail 14958-14960, up to the Redhorn Pass (y -151/-152).
Expected result: the gate's grey at the gate and on the mountainside beside it, easing into the existing rock toward the pass.

## Edit and acceptance

Batch / shared handoff: alone (branch `claude/moria-granite-mountain`).
Map identity: adra-2026-09-20-9c10a6c6; no layout, overlay, found or bake change.
Edit / owned layer entries: the land's rock colour is no bake product: WorldTerrain.region_rock_image() makes it per cell from the
regions' `land` when the land loads. The mountain has no rooms, so a room's own colour could not reach it; instead a new hand
file `data/overlays/rock_hand.json` (read only by the client) holds spots of rock, laid over the regions' rock cell by cell
(WorldTerrain.paint_spots()): RH.1 at (366, -159.5), rock 6c6e72, whole within 4 cells (the gate cliff, 14963/14968, the
summit), easing by 10 (the pass, about 0.1 left there). 6c6e72 is the colour the land's shader draws as the gate's face is drawn
(the land draws a hex lighter than the gate's rock shader does): measured off screen on the west-facing cliff beside the gate,
gate face about (0.31, 0.32, 0.33), the cliff after (0.31, 0.32, 0.32); the gate's own hex b8b8b3 drew near white.
Undo: drop RH.1 from rock_hand.json (or revert the commit).
Dependencies / unresolved choices: none. The summit's top stays turf (ground cover, not rock).

## Result and handoff

Geometry acceptance: no geometry change.
Focused checks / batch quick gate: region_rock_smoke (spot whole, easing, none past the reach, dip kept, the shipped spot read);
quick gate below.
Found refresh: not needed; no bake (the file is not a bake input).
Visual acceptance: requested off-screen, before/after picture page (the user's orbit at the gate, close front, the mountain from
the north-west, from the pass, a wide view over the pass).
Branch / SHA / dirty paths: see the hand-back.
Status / next action / blockers: done; the user accepted the before/after page, 2026-10-26 ("Great job, land it").
