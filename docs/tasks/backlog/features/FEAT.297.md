---
id: "FEAT.297"
kind: "feature"
status: "open"
priority: "P1"
area: "feature"
renamed_from: []
owner: "unassigned"
stage: "user"
stage_note: "verified by shots 2026-11-27: far shrink reads: against the overview, the outlying houses and huts at 114553 (west house, north hut, field sheds) come out about 0.55-0.65 of the land's own s"
---

# FEAT.297 — Distance dial: buildings at 0.8 of the room, landmarks keep their size

Type: task (refine after FEAT.294; design the buildings part with FEAT.271)
Area: world/buildings
Depends on: FEAT.294, FEAT.271 (houses: a model outside on a flat base, the inside a place of its own)
Owner: unassigned
Branch / worktree: when assigned

> **Postponed by the user, 2026-11-17:** "The buildings i would do separately and with a lot of care and testing"; "Too many
> issues with the buildings already. We probably need to combine this with the special objects and models used for buildings".
> Do not start it from the distance-dial track; plan it with the special objects track first.

## Goal and scope

The user, 2026-11-16: "buildings that take a full size of the room. They look gigantic and probably have to go. ... scale
down the buildings already today. They should not take full room, but 0.8 or so. When zooming out, they should shrink too,
a bit stronger than the room does." And: "Possibly entrances, possibly towers. They might just keep a bit more of their
size on large distances." Bridges, ships and gates stay as they are.

Spec: [distance-dial/spec.md](../../distance-dial/spec.md); facts: [code-facts.md](../../distance-dial/code-facts.md);
[inventory.md](../../distance-dial/inventory.md) section D.

Three parts:
1. **Buildings at 0.8 near.** A building seen from outside takes about 0.8 of its room (or rooms), not all of it. A
   building of several joined rooms shrinks as ONE about its common middle, never room by room. What it leaves is yard:
   ground of the room's kind, and from each door a short path to the room's exit on that side, so every way in still
   reads. This is a look decision of the bake where the bake draws the building (the user, 2026-11-09: the bake decides
   the look); find out per kind of building who draws it (prop bake, town kit, house models via
   `PortalIcon.place_model`, street buildings in `room_town.gd`) and put the 0.8 in the one place that owns it.
2. **Buildings far (STRUCTURE on the dial):** size 0.8 -> about 0.45 of the room with distance, never multiplied. The
   building the figure is in or beside is at the near value.
3. **Landmarks (LANDMARK on the dial):** entrances, cave mouths, towers, town miniatures, giant landmarks keep more of
   their size: 1.0 -> about 0.8, and never below a readable size on screen. `HorizonView` already keeps far landmarks at a
   screen angle; the two rules must agree at the hand-over. Town miniatures HOLD (in the POC Bree's miniature shrank with
   the trees and vanished behind its hill: `img/bree-junction-low-size06.jpg`).
Props with a meaning (POINT: a well, a signpost, a shed, a cart): 1.0 -> about 0.6, never multiplied; through
`MapProps.place` / `PropDetail.apply`.

FIXED, do not touch: bridges, ships, gates, city walls that belong to a town's own model, hobbit holes cut into land.

Out of scope: insides of buildings; instances; FEAT.271's own model work.

## Acceptance

- Rule: a building's doors each connect by drawn ground to the room exit they serve, at every t.
- Rule: joined rooms of one building keep touching at every t (no gap between its parts).
- Rule: a LANDMARK never draws smaller than the readable size; a STRUCTURE is never taller than its near size.
- Rule: nothing FIXED changes with t.
- By eye at 118097 (Combe: houses beside a wood): near houses no longer fill their rooms; far houses sit small among
  small trees; the village reads as a village. At 117098: the Bree miniature holds its size.

## Validation

- The rule tests; pictures at 118097, 117098 and one town street, before and after, landscape and room views.
- Part 1 changes what the bake draws for some building kinds: iterate with `tools/preview_bake.sh` and one capture, the
  full bake is the package's.
- `tools/quick_gate.sh`, `tools/handover_check.sh`.

## Decisions and evidence

- `img/combe-today-size035-mixed.jpg`: full-size houses beside shrunken trees; the houses dominate.
- All entrance, tower and house models are fitted by one function (`PortalIcon.place_model`, with a `tallest` cap).
- Open: buildings that are entered on the world grid (not instances): what the 0.8 does to their walls and doors when
  the figure is inside; whether part 1 should land before the dial (it is useful by itself and the user asked for it
  "already today"): proposed yes, as this ticket's first step.

## Handoff / resume

Updated: 2026-11-26 CET (FEAT.271 step 7, batch H job H2, branch fix/batch-h)
Commit: see the branch (structure dial class, runtime only)
Implemented: part 2 (the far shrink). Part 1's near sizes are the bake's (tools/house_spaces.py SHARE, hut 0.45 ... hall 0.8,
decided 2026-11-23; BuildingFront rows scaled to their row). New dial class STRUCTURE (DistanceDial.STRUCTURE, data file
`classes.structure.size_far` 0.56 = 0.8 -> about 0.45 of a room): DistanceDial.structure_at(dial, t) is the one size rule, 1 at
t = 0, linear to size_far, never over 1. BuildingFront.dial_class() is the one class rule (bake row piece house/hut/chapel, or a
house model on its pad; not cut into the land, not in a miniature's room); LocalSpaceRoot.stand_model() marks the model once stood
(mark_structure(): its transform and its door's foot), DialFollow.follow() draws every drawn root's building each frame
(BuildingFront.hold_structures(), sized() about the door's foot, so the door stays where the laid land meets it). The building
whose outside room or own room the figure is in stays near (structure_t()), at any zoom.
Decided by the worker (Fable unavailable), 2026-11-26:
- Towers, dark towers, gates, town miniatures, doors in rock and hobbit holes keep their size (not on the class); part 3's landmark
  dial for towers/entrances is not done here (they hold at full size, which meets "landmarks keep their size").
- Sized about the door's foot (the model's -Z face at its base), not its middle: the door and its path never move; what the
  building gives up is yard at its back and sides.
- A miniature's member rooms (Combe's houses: space fields-of-combe and its nested houses) stay at their frame's scale: the
  miniature holds as a whole (part 3, town miniatures HOLD); so at 118097 nothing changes.
- size_far 0.56 is of the bake's near size, so a hut (0.45 near) goes to about 0.25 of a room far off, a hall to about 0.45.
Validation: tests/structure_dial_smoke.gd (new, fast: class rule, size rule for any numbers, door stays put, top never rises,
the figure's building near, a tower untouched, re-stood model). Uncached green: structure_dial, distance_dial, readable_size,
house_door, architecture, building_fronts, inside_front, placement_contract. entrances_smoke red on this branch's base too
(house-1152 no model; 12861 and rivendell-2 doors under land): not this change (same reds with local_space_root.gd at HEAD).
Pictures (off screen, storage/houses-1125/feat297-captures: 118097, 114553 Black Hill Market Square (Emyn Beraid), 117736 at
play/wide/far; feat297-before has 118097/114553 wide/far with size_far 1): at 114553 the far houses and huts shrink on their
doors, the market square's own houses stay near; the village reads; 118097 unchanged (miniature).
Next action: the coordinator packages it (no bake: runtime and data/render only).
Blockers / unverified: a model with a ModelFooting foot under it on a slope scales its foot too (pivot at the model's base, so the
foot's bottom may lift off lower land far off; not seen in the pictures); part 3 (landmark dial for towers, the readable floor)
and the POINT props are left for later.

## Verification 2026-11-26: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> At 114553 the near view reads well: the houses are smaller than their rooms, the inn's door stays on its path and the village reads. But the pictures hold no far zoom, so part 2, the far shrink to about 0.45 that this change adds, cannot be seen at all. The overview is a wide view with nothing to compare against. Part 3 (the landmark dial and the readable floor) and the POINT props (about 0.6) are not done, by the fix's own note, and the user's words ask for all three parts.

Look at: 114553 at far zoom, before (size_far 1) and after, side by side: the huts and houses should shrink on their doors while the market square's own inn stays near. A tower or entrance far off for part 3. The ticket should stay open for part 3 and the POINT props.

Pictures:
- <storage>/ticket-shots/2026-11-26-2004/FEAT.297/114553-play-north.png
- <storage>/ticket-shots/2026-11-26-2004/FEAT.297/114553-play-south.png
- <storage>/ticket-shots/2026-11-26-2004/FEAT.297/114553-overview.png
- <storage>/ticket-shots/2026-11-26-2004/FEAT.297/114553-close.png

## Re-shot 2026-11-26 (coordinator)

The verifier's fail of 2026-11-26 was only a missing far picture (laptop coordinator: back to shots, not fixing).
Capture rooms: 114553
Capture views: far
