---
id: "FIX.893"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
---

# FIX.893 — A flat blue hole in the land beside the Prancing Pony (117079): the inn's shifted local frame leaves its cell uncovered
## Goal and scope

The laptop's lane 7 pictures on main 570a0b780 (<storage>/dev-1204/lane7/lane7-inn-117079.png and lane7-inn-wide-117079.png) show a flat,
uniform blue rectangle a cell wide beside the Prancing Pony Inn 117079 (11103264, Bree), on the side of the Towering Stable 117613, with a
paler square in one corner. It is no water: no room round 117079 is a water room, deck, dock or marsh (data/world/water.json), and the hand
layers give its neighbours nothing but elevation. The inn's door room stands in its own local frame, shifted (data/overlays/layout_hand.json
mume:11103264 `local` at 243.1, FIX.117 (a): "in the inn's own frame from the east column to the middle, a cell wide, so that it stands under
the porch and round door of the inn's model"). Likely the cell the frame moved off is left with no ground drawn over it, and the backdrop
(or the land cut for the frame) shows its colour. To be found from the drawn nodes, not guessed.

Fact and owner: <tools/facts.py who: the land under a room drawn in a local frame (the land's cut for a frame)>

## Acceptance

- No cell of the world beside a room drawn in a shifted local frame shows the backdrop: the land or the frame's floor covers it.
- A drawn check over every `local` room of the hand layer (no hole in the land the frame leaves).

## Validation

The views pony-hole-high and pony-hole-street (<storage>/dev-1204/lane7/VIEWS2.txt); the drawn check; quick_gate.

## Decisions and evidence

- The retake (<storage>/dev-1204/lane7/retake/, main 570a0b780): pony-hole-high shows the flat uniform blue plate filling the cell north of
  the Pony's room against the stone wall, its paler square in one corner; 806-pony-lounge shows the same blue on the lounge 117610's east
  side and at the picture's left edge: not one cell, likely every cell Bree's shifted inn frames leave.

- Seen by the laptop's lane 7 pictures and read by the Blue Mountains session, 2026-12-04; filed at the Coordinator's word.

## Handoff / resume

Updated: 2026-12-04 (CET)
Commit: none
Implemented: nothing
Validation: none
Next action: find what is drawn (and not) in that cell: the land's cut for the frame, the frame's floor, the room's plate
Blockers / unverified: whether the blue is the backdrop, a water sheet or an untextured plate

Probe 2026-12-04 (main 48a947fe5; <storage>/houses-sides-1202/fix893/probe-2026-12-04.txt): a grid of points round the Pony's centre, every
mesh of the window whose box covers each: at dx +8, dz 0 (east of the Pony's middle, half a cell over) NO mesh at all is drawn: no land, no
room's plate, no roof. Every other point has a room's TerrainSurface. So the blue is the backdrop through a hole. Likely cause: the Pony's
door room 117079 is INDOORS, draws its own plate, and the land is cut at its grid cell; its hand `local` placement (FIX.117 (a): "from the
east column to the middle", at 243.1 against its cell 244) draws the plate over the shifted rectangle, so the east strip of its cell is
covered by neither. Next action: find the one place the land's cut for a room is decided (the room's grid cell) and make it the drawn
rectangle the room's plate covers (or the plate cover its cell): one rule for every `local` room, the drawn check from Acceptance.

