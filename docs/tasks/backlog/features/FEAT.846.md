---
id: "FEAT.846"
kind: "feature"
status: "open"
priority: "P3"
area: "feature"
renamed_from: []
owner: "Caves check"
verification: {"scenario": "room_steps_smoke passes"}
topic_plan: "self"
fast_check: "room_steps_smoke"
deep_check: "landing gate"
implementers: ["Caves check", "ecfab2e5-2453-5c19-84f4-d6d3b7ae532a"]
review: {"reviewer": "indemma-reviewer (fresh, Opus)", "day": "2026-12-28", "sha": "a58d5336c3cc", "verdict": "land", "check": ["room_steps_smoke"], "source": "storage/topics/chasm-light/walk-review.md", "topic": {}, "recorded_by": "ecfab2e5-2453-5c19-84f4-d6d3b7ae532a"}
stage: "baking"
branch: "feat/room-steps-1228"
worktree: "mume3d-room-steps"
stage_note: "package nb4a-1228"
assignment: {"session": "ecfab2e5-2453-5c19-84f4-d6d3b7ae532a", "name": "Caves check", "machine": "archalpha", "worktree": "mume3d-room-steps", "branch": "feat/room-steps-1228", "started": "2026-12-28T02:01:58Z"}
---

# FEAT.846 — Step about inside the room (experiment, off by default)
## Goal and scope

Request: see "Request" below.
Outcome: with the developer switch on, Shift and the walking letters move the figure inside its room; letting Shift go at a way out takes it.
Fact and owner: figure.gait and input.held gain a reader, src/runtime/app/room_steps.gd; no new fact.

## Acceptance

- Off as shipped: Shift with a walking letter takes the step to the next room it always took.
- On, Shift with the walking letters moves the figure on the room's own floor and never off it, round people and furniture; a walk begun inside a bush or a thing gets out of it first.
- Letting Shift go close to a way out, or pushed against the room's edge on that way's side, sends that one step; anywhere else the figure stays.
- A deathtrap or a fall is never offered; losing the keyboard, a place the game has not confirmed and a move not yet answered send nothing.
- The others keep their places; one turns to the player only when they speak with each other or fight.

## Validation

room_steps_smoke; key_presses_smoke, spammed_moves_gait_smoke and third_person_keys_smoke for the keys and gaits it shares.

## Decisions and evidence

77 real rooms walked in eight directions each (2026-12-28): nobody left the floor; review and logs in <storage>/topics/chasm-light/ (walk-review.md, walk-run-5.log).
Not covered by a test: the steep-ground rule, two people of one name, FALL and DAMAGE exits, a fight or a ghost peek begun in mid-walk.

## Handoff / resume

Commit: bc74bca870
Next action: land, then the user tries it.

## Request 2026-12-27 and 2026-12-28

The user, 2026-12-27: "Check one totally crazy idea - free walking in the room. Let the char walk in the actual room, normally. May be while holding shift? So you walk in the room and cannot leave it, until you let shift go. You shall not fall and leave the playable area or so. When you enter close enough to the border and let shift go, you leave into the desired next room." The user, 2026-12-28: "Others should not depend on you that much, they should only depend on you in interactions. Talking, fighting. i.e. if you talk to them and they to you, they may turn. Well, build it in experimental way, Do not mention it anywhere much". Built on feat/room-steps-1228: src/runtime/app/room_steps.gd, off by default, switch on the developer page. No Changelog trailer on purpose.

## Independent review 2026-12-28 · bc74bca87012 · indemma-reviewer (fresh, Opus)

- reviewer: indemma-reviewer (fresh, Opus)
- day: 2026-12-28
- sha: bc74bca87012
- verdict: land
- check: room_steps_smoke
- source: storage/topics/chasm-light/walk-review.md
- recorded_by: ecfab2e5-2453-5c19-84f4-d6d3b7ae532a

## Independent review 2026-12-28 · a58d5336c3cc · indemma-reviewer (fresh, Opus)

- reviewer: indemma-reviewer (fresh, Opus)
- day: 2026-12-28
- sha: a58d5336c3cc
- verdict: land
- check: room_steps_smoke
- source: storage/topics/chasm-light/walk-review.md
- recorded_by: ecfab2e5-2453-5c19-84f4-d6d3b7ae532a
