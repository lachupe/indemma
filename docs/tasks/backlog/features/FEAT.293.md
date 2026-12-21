---
id: "FEAT.293"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "Caves"
stage: "in-progress"
branch: "feat/indoors-293"
worktree: "mume3d"
assignment: {"session": "01a292b2-0eca-72e1-9cbb-d44fd12c82a0", "name": "Caves", "machine": "archalpha", "worktree": "mume3d", "branch": "feat/indoors-293", "started": "2026-12-21T01:18:49Z"}
---

# FEAT.293 — Third person indoors: lid and near-wall cutaway

Type: research, then prototype
Area: camera
Depends on: FEAT.291
Owner: unassigned
Branch / worktree: when assigned

## Goal and scope

The user, 2026-11-16: "It also makes sense to try and allow to use the third person indoors. Somehow drawing the lid and at
the same time not trapping the camera inside, allowing to go out and 'remove' the lid. This might make the whole fps mode
much less needed." Code facts: [code-facts.md](../../distance-dial/code-facts.md) (Indoors, lids).

Today indoors: the orbit camera looks down into rooms whose lid is taken off and never shows ceilings; ceilings exist only
in first person. Walls between eye and figure already fade (`Chamber.fades`), instance rock fades along the line of sight
(`InstanceSurround.update_view`), and the orbit camera has no collision with walls or ceilings.

The wish: the low third-person view of FEAT.291 also under a roof, in caves and in instances: the room reads as a room
(walls, a ceiling overhead where the camera can see it), and the camera is never trapped: what stands between eye and
figure is cut away.

Step 1, research (no code landed): a short note in this ticket answering
- Where is the camera at the landscape view's distance (about 20-30 units) in a 16-unit room: outside it, usually inside
  the neighbour or inside rock. What do `Chamber.fades`, `WindowRoofs.update_roofs` and `InstanceSurround.update_view`
  already do in that position, shown on four pictures: a house room, a street room under an upper storey, a cave room in
  an instance, a Moria hall.
- Three designs with one picture or sketch each: (a) dollhouse: the lid stays off, the near walls fade (today's rules at
  low tilt); (b) cutaway lid: the ceiling is drawn but dissolves in a cone round the line from eye to figure; (c) close
  camera: indoors the view closes in to stay inside the room, ceiling drawn, near wall faded.
- Cost and risk of each; what first person still gives that these do not.

Step 2, prototype of the chosen design behind a debug switch, pictures of the same four rooms, then the user chooses.
Only then a build ticket.

Out of scope until the user chooses: removing or demoting first person; great halls (scale classes underground are
FEAT.104's later part).

## Acceptance

- Research note with the four pictures and the three designs, readable without the code.
- A prototype of one design, switched on by a debug flag, with pictures of the four rooms from two yaws each.
- Rule for whichever design is built: the figure is never covered by a wall, lid or rock in the low view indoors.

## Validation

- Pictures off-screen (Light job) of the four rooms; pick the rooms from the map and name them in the note.
- No gate needed for the research step; the prototype goes through `tools/quick_gate.sh` only if it is to land.

## Decisions and evidence

- Until this is built, FEAT.291 falls back to the Room view tilt under a roof and in instances.
- The lid over the current room is "taken off" today (`MapRoof.take_off`); `looms()` uses `CLOSE_ZOOM 60` and
  `CLOSE_REACH 26`, tuned for a steep camera.

## Handoff / resume

Updated: 2026-11-16 CET
Commit: none (ticket only)
Implemented: nothing
Validation: none
Next action: research note, after FEAT.291
Blockers / unverified: which of the three designs; decided on pictures by the user
