---
id: "FIX.1585"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"visual": "Pictures of 96472 and 37879 after a bake show level floors, a straight ramp in the lower room and no slit under the walls"}
topic_plan: "self"
fast_check: "tests/test_built_floor.py"
deep_check: "built_floor_smoke, terrain_smoke, drawn_height_smoke, native_bands_smoke"
implementers: ["1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a", "House kit"]
landed: "5f9e243109de 2026-12-24"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# FIX.1585 — Dwarven kit walls hang over a lower floor: a slit under the wall shows the void or the lava behind (37879 north, 96472 north)
## Goal and scope

Request: the user's words and the pictures below.
Outcome: a built floor is level over its room; the lower room of a pair carries the height in a straight ramp before the way; a wall's foot stands on the floor drawn under it. Natural ground keeps its soft shape. Not here: treads in the opening (FIX.1590), the gates' height (FIX.1566).
Constraints: ADR 0499 (an exit is walkable), ADR 0190 (one hall, one floor).

Fact and owner: new: floor.built, bake/layout_py/built_floor.py:built

Capture rooms: 96472, 37879

## Acceptance

- A built room's floor stands at its own height up to the foot of its walls, whatever its neighbours' and corners' heights.
- The lower built room rises in a straight ramp of at most 5 units before a joined way.
- Two rooms give one height at each point of the line they share, one of them built or both.
- Land, streets under the sky and natural caves keep their curve among themselves.

## Validation

tests/test_built_floor.py, built_floor_smoke, terrain_smoke, drawn_height_smoke, native_bands_smoke. Pictures of the capture rooms after a bake.

## Decisions and evidence

Cause, rule, counts and the chosen steepness: storage/topics/feat-633/review-43/claude-1221/fix-1585-1589.md. The steepness (1 in 2 to a gap of 2.5, at most 5 units long) is the worker's choice; no ADR states one.

## Handoff / resume

Next action: bake, then pictures of the capture rooms.

## Pictures of 2026-12-23

Seen on bake a7fb8319e3 in <storage>/topics/feat-633/review-43/claude-1221/pictures-bake2/second/gate37879-straight.png and gate96472-straight.png (brighten them): the floor at the wall's line lies up to about a step below the wall's foot, so the room's floor ends and lava or black shows in a long slit under the wall; at 96472 it runs the whole side, both sides of the gate. Outcome: a kit wall's foot always reaches the floor drawn under it, by rule, on sloping and stepped floors too. The half unit between gate and wall is FIX.1566, this is the height.

## Cause being studied 2026-12-23

The session 'Bake and house workers' has a reader on the cause together with FIX.1566 (<storage>/topics/bake-house-workers/1566-study.md). Start no second worker on it before that result.

## Study 2026-12-23

1566-study.md (<storage>/topics/bake-house-workers) does not explain the slit: the bake's ground at the wall is the upper floor, but the game's floor bends down inside the wall line (pictures-bake2/third/gate96472-top.png). House kit takes FIX.1585 and FIX.1566 together.

## Closing review 2026-12-25

Held (narrow). 96472 foot north is shown: floor flat to the wall, no slit. Missing: the straight ramp in a real lower room; 34387 west is a flat dark road and 37883 east cannot show the slope. Cheapest proof: a side camera at floor level along the ramp in 34387 west or 37883 east, or the height calculated from the nb1224c layout.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
