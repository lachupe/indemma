---
id: "FIX.620"
kind: "fix"
status: "superseded"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
superseded_by: "FIX.796"
closed: "2026-12-17"
---

# FIX.620 — Flicker: two surfaces drawn on one place (A3)
## Goal and scope

The user sees surfaces flicker in 16 map edits (cluster A3 and two of A2). Find which pairs of drawn layers can lie at one height, and remove the
largest such mechanism at its source, not room by room.

## Acceptance

- A detector over all drawn layers names each fight by its pair of layers, scored against the 16 tickets (caught, or why not).
- The largest mechanism is fixed at its source with a rule test (no map numbers); the others are described with a proposed fix.
- The user's live look decides each ticket: a still cannot show a flicker.

## Validation

The census before and after on the ticket rooms; the rule test; `tools/quick_gate.sh` once no package runs.

## Handoff / resume

2026-11-24: `tools/flicker_census.gd` ran on 778, 860, 1135, 413, 1196, 116166. It finds fights at 778 (door leaf on floor, rug on rug), 1196 (flowers on flowers) and 116166 (floor on land, floor on bridge), and none at 860, 1135 or 413, so it does not yet explain those three tickets. Nothing is fixed: the ticket stays open.

Updated: 2026-11-22
Commit: branch fix/flicker-class (WIP)
Implemented: tools/flicker_census.gd (never run); nothing in the game
Validation: offline frame check only (below); no Godot, no gate
Next action: run the census when no package runs (Next, below)
Blockers / unverified: the census is unparsed; every mechanism below is unmeasured unless it says measured

## State 2026-11-22 (WIP, branch fix/flicker-class): the detector is written and NOT yet run

Cluster A3 of `storage/laptop-channel/triage-ground-walls-2026-11-22.md`: MAPEDIT 214, 270, 413, 766, 778, 860, 805, 909, 916, 919, 936, 957,
978, 1135, plus A2's 196 and 913. Stopped here because the only detector that sees every drawn layer needs Godot, and package s1122m was baking
(no Godot until it ends). **No mechanism is fixed. No ticket is scored. Nothing below says what the user sees flickering.**

### Measured offline (main 29a2ea81c, the worktree's data/world, Python on the arrays)

Over all frames of edges.json.gz and all 172 lands of frame_land.bin, drawn as FrameLand.make() draws them for each storey (cut, under_floors(),
UNDER_ROOM), gap under 0.025 over an area over 0.005 cell:
- two room rectangles of one frame and storey overlapping at one floor (gap under 0.05, overlap over 0.02 cell): **0**
- a frame's land within the gap of a room's flat floor: **0**

Control: the same check with the gap raised to 0.07 fires on 1,941 rooms (the land's designed 0.06 under a room), and 120 room rectangles overlap at
any height (only 4 of those at one floor, each under the 0.02 cell area), so the zero is not a check that cannot fire.

So these two pairs are ruled out **for flat floors**, including the frame tickets (766, 778, 860, 916, 919, 936, 957, 913), whose cause must be
another pair. Not covered: a room's relief (only its lowest point is modelled by the client's floors_of(), and this check ignored relief),
the frame's skirt, nested spaces' own ground, props, ways, water.

By reading the code, not measured:
- The world's land is drawn LAND_UNDER (0.3) under its heights (world_terrain.gdshader `base`), so a plate at the land's height should clear it;
  the shader's other terms (`under`, `drop`, `footprint_drop`) were not checked.
- WorldTerrain is off inside a frame (`active = active_frame == WORLD`); an older comment in FrameLand still speaks of the world's land under an
  instance. Check it with the census.

### Candidates, from earlier probes (dated, to be re-measured)

- **Props flush with the floor** (FIX.571, no code landed): at 105219 on 2026-11-20 flower-bed patches, fountain and pool bases, door leaf sills and
  chessboard squares lay within 0.03 of the floor or of each other. The strongest lead for 778, 860, perhaps 1135.
- **A way's head flush with a deck** (FIX.525's remainder): 8 rooms, 116166 among them (413).
- Abutment against deck (3184, 909) and a stair's well floor (13241, 766) were fixed in 1193ba903; both tickets await the user's look.

### Next

1. Once `tools/godot_slot.sh --package-status` shows no package: run `tools/flicker_census.gd` (it has never been parsed or run; its `.uid` is not committed yet,
   Godot makes it on the first run) on the 15 ticket rooms and a sample of rooms, through `run.sh --headless`:
   `./run.sh --headless --script tools/flicker_census.gd -- --map=$(tools/store_paths.py map) --rooms=902,1983,116166,13240,105219,17246,3184,108329,11509,117079,117087,14532,107788,709,1618 --out=FILE`
   Its land layer is an estimate (at_local less LAND_UNDER, in owned cells); confirm it on one known case.
2. Group the hits by pair of layers, leaving out pairs of one material; fill the catch table per ticket.
3. Fix the largest mechanism at its source with a rule test; describe the others here. Replace `tools/deck_surfaces_probe.gd` if the census covers it.

## MAPEDIT.913/916 pictures through the capture console, 2026-11-25 (parked: features first, the user's order)

On main 65894aa35, off screen on the GPU (storage/tmp/ground-flicker-1 to -4). Not reproduced in still frames:
- At rest, five shots of an unchanged play view (orbit 46, pitch 0.7) of 1618 (MAPEDIT.913) and 108329 (MAPEDIT.916) differ
  only in water foam, wind in the foliage and the hedge's see-through fade: no ground pixel changes from frame to frame.
- The land is not the second ground there: `#hide land` changes only foam and shadow edges, at rest and along walks (1618 to
  1617 and 1619, 108329 to 1698, 1699 and 1621, at a quarter, half and three quarters of each step; at most 2410 pixels, none
  on a floor). Hiding the local spaces does not change the floors either.
- 1618's floor is one plate (Ground/TerrainSurface at height 0) under the pier's props; 108329 (a third-size room of the
  elven village drawn in the Grey Havens' frame) has its plate at 0 beside 1698's and 1699's, all at 0. The green beside
  the statue is a raised flat plate inside the hedge's enclosure, not a mix with the paving in a still.
Left: a flicker needs the camera moving (the user's own look) or a pair the stills cannot show. Next: run
tools/flicker_census.gd (branch fix/flicker-class, FIX.620) on 1618, 108329, 1698 and 1699, and look live while turning the
camera; the pier's dark slab under the water at its east edge is worth a look (913: "piers drawn below the pier").

Capture rooms: 1135, 1196, 116166

## Cases to check

The user, 2026-11-30: flicker shows only live, so these go on the acceptance tool after package s1130f lands (B8 step 2: the land
under a deck's end rests under its underside; the census counts a miniature's terrace as one surface).

| room | name | what to look at |
|---|---|---|
| 709 | dock (MAPEDIT.196) | Walk the dock's land end: no flicker where the planks meet the ground. |
| 902 | bridge end (MAPEDIT.214) | The bridge's end over the bank: no flicker under or at the planks' end. |
| 116166 | bridge end (MAPEDIT.413) | The same at this bridge's end. |
| 3184 | bridge (MAPEDIT.909) | The bridge's ends: no flicker; one bridge drawn, not two. |
| 17767 | upper storey over 5994 (tower) | Stand in 17767 and in 5994 below it: does any floor or the stair lining flicker? |
| 762 | tree-top over 619 | Stand in 762 and in 619: any flicker of the floor or the land under the tree? |
| 12591 | storey over 12590 | Stand in 12591 and 12590: any flicker at the floor or the way between them? |

## Verification 2026-12-01: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> UNSURE: flicker can't be seen in still pictures, and the handoff says nothing is fixed and the census found no fight at 1135. The field at 1135 itself looks normal.

Look at: Live or moving view of 1135, 1196 and 116166 for flicker; the flicker census output.

Pictures:

## Superseded 2026-12-17 (old-bugs batch 10)

The class this ticket chased (two drawn surfaces at one height) was taken at its source by FIX.796 (the user's root-cause run of
2026-12-02, "one surface, one light, one water"; done 2026-12-11):
- d9075d8a25 (FIX.796 step 4): one surface registry, one rank per layer (bake/shared/surface_rank.py, SurfaceRank.offset() in the game);
  tests/test_surface_rank.py forbids a private LIFT/UNDER height in src/ and bake/.
- eaf99d000b: a deck in a frame's land lays no water of its own (the Grey Havens piers; Fixes MAPEDIT.913).
- The props mechanism (props flush with the floor, the strongest lead above) by FIX.571, b5d85a693a: FloorClear.lift(),
  tests/prop_floor_clear_smoke.gd.
- The detector, tools/flicker_census.gd, is on main and names the nodes of each fight.
Of the 16 map edits: 8 done (214, 413, 766, 909, 936, 957, 978, 1135), 3 superseded, MAPEDIT.913 needs-verification;
MAPEDIT.778 and 919 say "Covered by FIX.796 ... close when that ticket's verification on this room passes"; MAPEDIT.860 stays
open for the user's live look; MAPEDIT.196 is routed to the water track (BAKE.5 with FIX.246). Each keeps its own record and
live look; nothing is left for this umbrella.
