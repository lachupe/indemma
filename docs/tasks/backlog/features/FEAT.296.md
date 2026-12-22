---
id: "FEAT.296"
kind: "feature"
status: "done"
priority: "P1"
area: "feature"
renamed_from: []
owner: "unassigned"
closed: "2026-11-27"
---

# FEAT.296 — Distance dial: hedges, walls and rock lines lower with distance

Type: task (refine after FEAT.294)
Area: world/sides
Depends on: FEAT.294
Owner: unassigned
Branch / worktree: when assigned

## Goal and scope

The user, 2026-11-16: "Hedges, rock lines etc are also area objects. They stand and control a certain volume. They might
react differently, but this is the same principle." Spec: [distance-dial/spec.md](../../distance-dial/spec.md); facts:
[code-facts.md](../../distance-dial/code-facts.md); [inventory.md](../../distance-dial/inventory.md) section B.

Put what stands along a room's side on the dial: hedges, walls, fences, boulder and rock lines, thickets, band trees on
a side. They are AREA pieces whose volume is a strip along the side:
- the strip's LENGTH and place never change (it is the room's edge and what it closes);
- near the figure everything is as today (a closed side reads closed; the height rule for a closed side holds at t = 0);
- far away the strip gets LOWER (first curve: height 1.0 -> about 0.5; thickness with it for hedges and thickets); rows of
  separate pieces (boulders, band trees) may also become smaller-and-more like other AREA pieces, as long as the row
  stays unbroken.

Hooks: every baked side piece passes `SideDraw.poses_of` / `build_tile` and `SideKitDraw.build` (tiles rebuild on a
budget of 2 per frame, so no per-step rebuild of tiles: use the per-instance shader route of FEAT.294 with a class whose
scale is vertical only, or mostly vertical). Old per-room side builders (`BarrierBatch.commit`, `BandKit.band_flush`)
where they still draw.

Decide and record: which side kinds only get lower (walls, fences, kit walls: a wall scaled in height stays a wall; its
stones get flatter, check that it still looks like masonry), which get lower and finer (hedges, thickets, rock lines),
and which never change (gates and openings: FIXED, with the wall beside them meeting the gate's height at the gate: a
far wall lower than its gate needs a rule; city walls that belong to a town's own model: FIXED).

Out of scope: cliffs, banks and anything that is land (FIXED); doors.

## Acceptance

- Rule: at t = 0 every side is as today (the existing closed-side height rule is checked at the near value).
- Rule: at any t a side piece that closes a side is still drawn and the strip has no gap (FIX.505 holds on the dial).
- Rule: an opening (gate, door, gap) is never covered or widened by the dial; the wall meets it.
- By eye, landscape view at 117098 (dry stone walls round the fields) and 7649 (boulder rows): far walls and rows read as
  field boundaries on the land, near ones as today; no step in height along one wall (the scale is per piece by its own
  distance, so a long wall slopes down smoothly into the distance; if that reads wrong, scale per side by the side's
  middle and say so).

## Validation

- The rule tests; pictures at 117098, 118097, 7649 with the views of poc/README.md, before and after; the walk sequence.
- `tools/quick_gate.sh`, `tools/handover_check.sh`.

## Decisions and evidence

- `img/bree-junction-low-13deg.jpg`: today's walls from the landscape view (they read well near, heavy far).
- Kit walls already fade between camera and figure (`SideKitDraw.fade`, `FADE_REACH 48`): keep that, it is FEAT.291's
  neighbour.
- Not traced yet (inventory, last list): the bake side of side kits; how many sides the old per-room builders still draw.

- Decided by the worker, 2026-11-19, coordinator to confirm (code: `SideDial`, `DistanceDial.LINE`/`LINE_THIN`,
  `distance_dial.gdshaderinc` dial_vertex(); numbers `classes.line` / `classes.line_thin` in data/render/distance_dial.json):
  - Per-instance shader route of FEAT.294, no tile rebuild: each side piece carries its class in custom data; t by the piece's
    own distance (a long wall slopes down smoothly; no step seen in the pictures, so no per-side scaling).
  - Only lower (LINE, height 1.0 -> 0.5 over the land under it, foot and length kept): field walls' stones (block), fences,
    deadfall logs, reeds, snow, ice. The stones of a dry-stone wall get flatter and stay stacked; it still reads as a wall.
  - Lower and thinner (LINE_THIN, height and depth across the side both 1.0 -> 0.5, length along the side kept): hedges and
    thickets (thicket model), tussocks (tuft), boulder and rock lines (rock, stone, rubble, scree). The across direction is the
    side's line, taken from that side's pieces in the tile; where a tile holds too little of a side to tell, the piece only
    gets lower. No smaller-and-more extras for boulder rows (spec "may"): left out, the row is never broken.
  - Fixed: an opening's own parts (frame, lintel, ford, mouth, kit door and mouth); a course piece within 4 units of one comes
    up smoothly to full height at it (the far wall meets its gate). Town walls and building backs (mesh wall), palisades
    (post), earth banks, ridge-lip crags, side trees, crowns, limbs, and the kit walls (SideKitDraw: a cave's rock face and a
    building's walls, with their door and arch modules: land and buildings, like cliffs and towns).
  - Traced: the old per-room builders (RoomSides.build_side(), BarrierBatch, RoomHedges) draw only city sides now
    (SidePieces.city_draws()): a town's own walls, gates and entrances, so FIXED; nothing to delete or put on the dial.
  - PiecePlacer's private DIAL_LINE (FEAT.298's vine rows) now uses DistanceDial.LINE: one class.
- Pictures 2026-11-19 (storage/dialsides2/before = sides held at size 1, after; views low 0.22:46, today 0.7:46, shoulder
  0.16:12, far 0.35:140 at 117098, 118097, 7649): near the figure identical; far walls and boulder rows lower and slimmer,
  still unbroken field boundaries; at 7649 the boulders between camera and figure (far from the figure) are lower too.

## Handoff / resume

Updated: 2026-11-19 CET
Branch: feat/dial-sides-2 (the WIP of feat/dial-sides brought onto main and finished)
Implemented: LINE and LINE_THIN classes, the gate rule, rule test tests/side_dial_smoke.gd
Validation: see the hand-over report (quick_gate, handover_check)
Next action: coordinator judges the pictures; FEAT.299 is next on the dial
Blockers / unverified: the walk sequence (moving capture) was not taken

## Validation 2026-11-20 (coordinator check)

Validation 2026-11-20 (coordinator check, main d7ac56611, Forward+, pictures in storage/check294/sides/; yaw 0, the other side
from storage/dialsides2): pass. Near the figure walls, fences and boulder rows as today (117098-shoulder.png, 117098-today.png,
118097-today.png, 7649-today.png); far walls and boulder rows lower and read as field boundaries on the land, unbroken, no step
along a wall (117098-far.png, 118097-far.png, 7649-far.png, 117098-low.png). The walk sequence, missing at the hand-over, was
taken (figure 0.25..1 of the way 117098 -> 117097, w117098-0.25..1.png, with 117098-low.png as 0): walls and rows slide
smoothly, nothing pops. Seen, not judged as this ticket's: snow pieces at 7649 stand as flat bright white blocks
(7649-low.png bottom left, 7649-today.png top right), proposed as its own check.
