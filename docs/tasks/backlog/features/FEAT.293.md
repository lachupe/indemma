---
id: "FEAT.293"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {"visual": "Figure visible under low indoor orbit in a house, covered street, instance cave and Moria from two yaws"}
topic_plan: "self"
fast_check: "Compare the existing chamber, roof, instance and sight rules against ADR 0069"
deep_check: "Matched low orbit views at two yaws in four rooms and camera smoke tests"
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

Updated 2026-12-21. The low orbit prototype is on feat/indoors-293 at 0da5282e74. Static checks only. Run the two camera smoke tests after clearance. Matched lists are in <storage>/topics/indoor293-high.views and indoor293-trial.views. Use tools/verify_capture.sh under the shared lock. Only the trial uses VERIFY_FLAGS=--third-person and INDEMMA_INDOOR_ORBIT=1. Compare both bearings in each room before asking for the design decision.

## Indoor camera study, 2026-12-21

Capture rooms: 120173, 11578, 3310, 36309

At the low tilt of 0.27 radians and a 40° field of view, a zoom size of 21 puts the eye about 29 units from its target at 16:10. The normal third-person preset of 36 puts it about 49 units away. These are unobstructed distances at full scale. From the middle of a 16-unit room even its farthest corner is only 11.3 units away horizontally. The camera will usually look through another room, a roof or rock. Moving the camera to the wall on every crossing risks sudden zoom changes.

Today the controller normally switches third person to the high pose when a room is indoors or in an instance. A low view is already supported by ViewRegime.THIRD. Chamber.fades checks the near wall against the line to the figure and its projected height. WindowRoofs.update_roofs takes off the lid over the body and can fade another blocking roof. A cave shell cuts walls and ceiling around the low view. InstanceSurround.update_view samples the line to fade blocking rock when see-through is enabled. Ordinary room ceilings still follow first person. A street below a workshop can remain open to the sky in the room data, so it needs a separate check.

Each sketch shows a side view. E is the camera, @ the figure and dots the line of sight.

    A   E             open top
          . . .             |
               . . . @      |
              ______________|

    B   E
          . . ___    _______
             |   . .        |
             |       @      |
             |______________|

    C         ______________
             | E            |
             |   . . @      |
             |______________|

- A keeps the roof off and fades the near wall. Least new rendering work. The player can see adjoining rooms but may lose the sense of a ceiling. The cave shell keeps its own cutaway.
- B keeps most of the ceiling and cuts a hole along the sightline. Stronger sense of enclosure. Higher cost because ceilings, decorations, roofs and upper floors must agree on the hole. Check for bright seams and popping at room boundaries.
- C brings the camera inside the room. No roof hole is required in a wide room. Narrow turns and stairs risk large changes of zoom or a wall between camera and player.

First person keeps an uninterrupted ceiling, shows details overhead and lets the player look through a narrow doorway from the character's position. Keep it available in every design.

The first debug comparison uses A to isolate what the existing cutaways can already do. This is a prototype choice, pending pictures and the user's design decision. Branch feat/indoors-293 at 0da5282e74. Enable INDEMMA_INDOOR_ORBIT=1 in a debug build and choose third person. The default stays unchanged. No release integration requested.

| Room | Why it exercises the view | Bearings |
|---|---|---|
| 120173 Living Room, Bree | House with a bedroom upstairs and three lateral exits | 45°, 225° |
| 11578 Chapman's Lane, Tharbad | Humble Workshop 11580 and rooftop 11579 share the lane's cell one and two levels above it | 0°, 90° |
| 3310 A Cavern, Shire | Michel Delving cave instance with a western passage and concealed way up | 90°, 270° |
| 36309 A Ceremonial Hall, Moria | High ceiling, pillars and stairs, without changing hall scale | 0°, 180° |

Compare high orbit at 0.8 and low orbit at 0.27, size 21. Check that the entire figure and floor at the feet remain visible, with no upper storey across the sightline. A forced orbit picture alone cannot prove the normal transition. Check view_modes_smoke and third_person_camera_smoke and walk through a covered entrance and back using the test navigator. Camera tests and pictures are pending the bake freeze d7e0ce9f63ba.

## 2026-12-21 transfer to UX & UI

The user closed the unfinished topics track. The indoor camera study and the debug-only prototype remain available to UX & UI at feat/indoors-293 @ 0da5282e74. No landing requested. Camera tests, comparison captures and the design decision remain outstanding.
