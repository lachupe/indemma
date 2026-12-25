---
id: "FEAT.108"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
legacy_id: "FEAT.108"
owner: "unassigned"
user_word: {"quote": "Close", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25 (pasted cities and instances list)", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# FEAT.108 — Generated door leaves for Portals and special entrance models
## Goal and scope

Options only, no build. Portals today show a model, a door, a window or a stairwell; the shut leaf in a doorway is a
kit piece, not something sized to the Portal. The user, 2026-10-24: "we will generate special models for such places
later, though we need to develop a way to generate the door leafs as well." Linked: FEAT.105 (Portals), FEAT.92
(595 west, "give the doorway a visible door leaf"), FIX.261 (the gaps round shut doors).

Today's state: PortalIcon.stone_door() (src/runtime/rooms/portal_icon.gd) is true when a hand `door_looks` "stone" is stated for
the way in (MapPresentation.stated_look()); build_cave_mouth(..., leaf) then stands one shut stone leaf in the cave
mouth, the dungeon kit's assets/dungeonkit/gate-door.glb (CaveKit.LEAF_FILE, CaveKit.opening()). Room doors use
RoomDoors.hang_kit_leaf() / hang_own_leaf() / hang_clump_leaf(). No leaf is made from a Portal's `size`, facing or
side; no open/closed state is shown at a Portal; gaps round a leaf are FIX.261's (tools/door_gaps.gd census).

### A. Door leaves sized to a Portal's opening
Inputs: the Portal's `size` (opening width, height), `facing`, the outside room's side, storey, and the place's
family (material and thickness) or the model kit.
- Single leaf: width = opening; double leaves: two halves for openings above about 1.6 m. Choose by width, or by hand.
- Hinge side: a rule (right of the player entering), or hand-set per Portal; pivot at the jamb so the leaf swings
  about its own edge; thickness and iron bands from the family (wood, stone, iron).
- Top: flat, or arched to fit CaveKit.opening() so no gap remains (FIX.261).
- Pros of a generator: every Portal gets a fitting leaf, no per-place art. Cons: plainer than a hand-made door.
- Miniature spaces (instances seen from far): leaf hidden or a flat painted panel; the open hole reads at that
  distance. Decide per look (model, door, window, stairwell).

### B. Opening with the door
MUME door state arrives as MMapper.Room.Door (docs/specs/mmapper_frontend_protocol_spec.md: `open`, `closed`,
`locked`, `iced`, `blocked`, `broken`, `molten`, `unknown`). Options: (1) static: closed leaf for closed/locked/
unknown, none for open/broken; (2) plus an animated swing about the pivot when the player opens or passes; (3)
plus a lock or ice cue. Needs the leaf to be its own node with a hinge pivot and a state input from the room's
door record; (1) is cheap, (2) needs an animation hook and a timing choice.

### C. Special entrance models for famous places
Tickets: MAPEDIT.93 Moria, MAPEDIT.94 Moria's East Gate (Great Gates), MAPEDIT.95 Fornost Erain, MAPEDIT.96
Rivendell, MAPEDIT.97 Bree, MAPEDIT.98 Lorien, MAPEDIT.99 The Grey Havens, MAPEDIT.100 Tharbad, MAPEDIT.101 Dol
Guldur, MAPEDIT.102 Goblin-town, MAPEDIT.103 Weathertop, MAPEDIT.104 The Dwarven Halls of the Blue Mountains.
1. Hand-made Meshy/Tripo model per place: best look and character; costs one model plus a door per place, needs
   cleanup and a Portal-fit step (size, facing), and the leaves must still be separate for B.
2. Parametric gate kit (arch, towers, portcullis, wall run, with width/height/material parameters): reusable for
   all town gates (Bree, Fornost, Tharbad, Grey Havens); less unique; needs a kit built once.
3. Frame + leaves generator (A plus a frame/arch around the opening, per family): smallest, covers every Portal
   and most famous doors (Moria's Doors of Durin need a special carved frame as an exception, option 1).
Recommended mix to judge: 3 as the base for all Portals, 2 for town gates, 1 only for the few unique ones.

## Acceptance

- A chosen option for A (leaf generator), B (door state/animation) and C (special models), recorded here by the user.
- Linked FEAT.105: Portals stay the one entrance model.

## Validation

<Named development check; quick-gate invocation; broader verifier/visual/live
follow-up if required. NO SLOT is incomplete, never a pass.>

## Decisions and evidence

2026-10-24, FEAT.105 cleanup: the user: 'we will generate special models for such places later, though we need to develop a way to generate the door leafs as well.' Options listed above; nothing built.

- 2026-10-28: the exits study's package 8 (fronts and mouths, Portal leaves sized and stated, plain ways in) is
  tracked in FEAT.141, with the user's open D5 (plain ways in by rule or by marks first; legend homes as a case).

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>
Proposed TODO / changelog text: <outcome, reason and remaining check>

- 2026-11-08, FEAT.144 final chain: part A's sizing only. `CaveKit.leaf_fit()` is the one rule that hangs the shared stone leaf in an opening (exact width
  and height, centred, on its floor); `CaveMouth.shut()` and `PortalIcon.inset_leaf()` use it; test `tests/cave_mouths_smoke.gd` `leaves_fit()`. Not done: generated
  leaves (hinge side, double leaves above about 1.6 m, family material and thickness, arched tops), B (door state) and C (special models) stay open; the Meshy
  shut-door leaves (`CaveMouth.LEAF_PIECES`) keep their own uniform stretch inside their rough frames.

## Closed by the user, 2026-12-25

> Close

Source: in chat to Orga Small, 2026-12-25 (pasted cities and instances list). Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
