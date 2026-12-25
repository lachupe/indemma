---
id: "FEAT.324"
kind: "feature"
status: "done"
priority: "P1"
area: "feature"
renamed_from: []
owner: "unassigned"
user_word: {"quote": "Close", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25 (pasted cities and instances list)", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# FEAT.324 — Movable door leaves on building models

## Goal and scope

A Meshy building model's doors open and shut with the game's exits, like the wall kits' leaves. Today a building model
carries its doors painted shut (or a dark painted hole), so an open exit still shows a shut gate and a secret door
cannot be hidden or shown.

The user, 2026-11-19, on the ruined castle of the Broken Road (`icons_castle_ruined_broken_road`, MAPEDIT.562):
"remove the gate, cut a hole, place proper door leafs on all 3 exits - each different, each differing in size. This is
one of the most complicated cases. If we manage this, we are good to go." And on the trial: "The leaves better swing
outward ... The door for the west tower should be more visible, it should sit outside of the socket, on it ... all
should open outwards."

Three parts:

1. **Model (done as a trial):** `tools/blender/door_leaves.py` cuts each opening out of a copy of the model, lines it
   dark (a short dark passage behind a door into a hollow building, a through cut into a courtyard), and turns the
   painted door into the leaf: the wall's own faces inside the opening become the leaf (double leaves split at the
   middle), or a plank leaf in the gate's own wood is made. Each leaf is its own node (`leaf_<name>`) with its origin on
   the hinge. Output: `<stem>_closed.glb`, `<stem>_open.glb` and `<stem>_openings.json` (wall, centre, width, height,
   through or not).
2. **Install:** install.py records a model's openings beside its piece (from the openings file) and keeps the leaf
   nodes; a building model with leaves is installed from the cut file, the uncut original stays the source.
3. **Bake and game:** the bake ties each opening to its exit (the hand line's portal, the opening's facing) and writes
   the leaf's kind; the game turns each leaf with its exit's state: shut, open (swung outward on its hinge; a stone
   block pushed out and slid aside), hidden (a secret door shut looks like wall). The user's rule of 2026-11-09 holds:
   the bake decides the look, the game only the state.

## Acceptance

- The castle of the Broken Road: the south gate (Before the Gates 15759 north) opens its two leaves outward when the
  way is open; the west tower door (A Hidden Trail 17932 east) is a plank leaf on the wall face, swinging outward; the
  hidden stoneblock (Plains by an Ancient Stone Wall 15757 west) is plain wall while hidden and shut, pushed out and aside
  when open. The underground way stays as it is.
- The way-station stable (Way Station's Stable 113720, MAPEDIT.229): both double stable doors work the same way.
- A model without an openings file draws exactly as today.

## Validation

Off-screen pictures of both models in the game, each leaf shut and open; then the quick gate. Trial stills (Blender,
2026-11-19) in the Models session's scratch: before / shut / open for all three castle doors and both stable doors.

## Decisions and evidence

- Draw buildings with their doors SHUT, cut them in Blender (2026-11-19). Empty dark doorways in the picture confused
  Meshy: the way-station drawn with empty 3 m stable doorways came back with one doorway turned into a gap splitting a
  wing and the other walled up; the same house drawn with shut doors came back whole. The batch notes say so
  (docs/image-batches/2026-11-19-models-2.md).
- All leaves open outward (the user, 2026-11-19).
- Openings measured for the trial (Blender axes: X east, Y north; `at` along the wall, metres, model at its installed
  size):
  - castle (14 m): south gate S at 1.43, 2.12 wide, 2.35 high, round top from 1.75, double leaf from the wall, wall
    0.3 thick, through to the garden; west tower door W at 3.97, 0.78 x 2.15, round top from 1.78, plank leaf grown
    0.1 over the frame on the wall face, dark 0.7 m reveal (the tower is hollow); east stoneblock E at 2.0, 1.2 x 1.3,
    square, leaf = the cut piece of wall 0.3 thick, through to the well court.
  - way-station (scaled to 14 m): south stable door S at -1.89, 3.9 x 2.75; west stable door W at 2.58, 3.88 x 2.6;
    both double leaves from the wall, dark 1.2 m stable behind.
- Known flaws of the trial: the cut takes a bite of the tower door's steps; a thin dark strip shows under the tower
  sill; the way-station roof has small gaps under the eaves at the inner corner (Meshy's own).

## Handoff / resume

Updated: 2026-11-22 (CET)
Branch: feat/gem-door-leaves
Implemented: parts 2 and 3. `tools/gem_leaves.py ROW` cuts a row's shut exits into leaf nodes (`leaf_<dir>_<room>`, a double `_l`/`_r`), writes
`<Stem>_Leaves.glb` beside the piece and records `gem.leaves` in imported_pieces.json; the bake ties each opening to its exit (`socket_bed.leaves_of()`,
the row's `leaves` in surface.json); the game hangs them under `GemGate_<direction>` (GemLeaves), so RoomDoors.set_door_open() moves them: no second
door system. Stone blocks slide (Door.slide). Cut: gem.blackened-outpost (111503 east, 111659 west), gem.savage-garden (15759 north gate, 15757 west
hidden stone, 17932 east tower door).
Row change: 562's exit table had the castle's doors the wrong way round (the small door on 15759, the gates on 15757, so the bake turned the castle
270); it now names the front gates on 15759, the stone block on 15757 and the tower door on 17932 (turn 180).
Validation: rule tests, Blender stills of each leaf shut and open, the real cut models loaded in Godot headless. No bake yet: pictures after the bake.
Next action: store push of the four `*_Leaves*` files' pack, then the package bake; pictures of both places, each leaf shut and open.
Open for the user: 17932's tower door is 0.80 m wide at the row's scale, under the 1.0 m rule: gem_spec keeps that one FAIL until decided.
Install: class `gem` in tools/meshy_kit/install.py (ceiling = the place study's target: rock 14k, compound 20k, big compound 24k, no slack) with the
catalogue data/props/meshy_kits/gem-models.json; the ordinary building cap and every ratchet are unchanged.
Waiting for feat/places-install-1, not cut here: 8345 west (gem.goblin-town: the command's dry run finds its door), 115247 north and 113719 north and
west (no row names these exits on that branch yet: give the row its exit table and measured doors, then the one command).
The door's `sill` (fix/gem-leaf-sill, 2026-11-22): the opening's bottom and the leaf's hinge stand on it, `height` counts from it; sill 0 cuts as before. gem.goblin-town is cut (8345 west, sill 1.68, dark closed reveal behind: the rock is a hollow shell, a through cut would show the far wall's back).
Not done: the way-station stable (113720, MAPEDIT.229) has no gem row yet; `tools/gem_leaves.py` cuts it once it has one.

## Verification 2026-11-25: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> needs a room to check: no picture of any cut building; the fix's own note says pictures only after the package bake

Look at: the ruined castle 15759 north gate, 15757 west stone block, 17932 east tower door, and the Blackened Outpost 111503 east / 111659 west: each leaf shut and open, swinging outward

Pictures:

Pipeline 2026-12-01 (ticket cleanup): branch feat/gem-door-leaves gone (2026-12-01); back to the open pool.

## Closed by the user, 2026-12-25

> Close

Source: in chat to Orga Small, 2026-12-25 (pasted cities and instances list). Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
