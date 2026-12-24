---
id: "FEAT.757"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "Playing area"
verification: {"test": "26 on a deck 2.0 wide and a ramp 3 wide: nobody off the floor or inside another, standing and fighting; size and zoom return"}
topic_plan: "docs/plan/combat-track.md"
fast_check: "crowd_smoke"
deep_check: "bridge_deck_crowd_smoke"
stage: "handed-over"
branch: "feat/757-one-floor-for-fighters@aa476316897b190f5073ccad06a8be893dc7ac20"
worktree: "mume3d-combat2"
stage_note: "ready for coordinator, no bake, lands after FIX.1640"
assignment: {"session": "2ece7520-b2f5-598d-a6fa-ca017a4c0762", "name": "Playing area", "machine": "archalpha", "worktree": "mume3d-combat2", "branch": "feat/757-one-floor-for-fighters@aa476316897b190f5073ccad06a8be893dc7ac20", "started": "2026-12-24T19:43:49Z"}
implementers: ["2ece7520-b2f5-598d-a6fa-ca017a4c0762", "Combat", "Playing area", "indemma-fixer (worker agent)"]
review: {"reviewer": "indemma-reviewer (fresh agent)", "model": "opus", "day": "2026-12-24", "sha": "aa476316897b", "verdict": "land", "check": ["crowd_smoke", "fight_wells_smoke", "combat_smoke", "bridge_deck_crowd_smoke"], "source": "storage/topics/crowd-review-1224/review-757.md (independent, fresh context; LAND)", "topic": {}, "recorded_by": "2ece7520-b2f5-598d-a6fa-ca017a4c0762"}
---

# FEAT.757 — One floor for fighters: nobody off the playable area; crowd size and camera zoom fit everyone
## Goal and scope

Request (the user, 2026-12-24, in the crowd review):
> I guess the 75% limit makes no sense,when we have to fit everyone on a bridge.
On "One floor rule": "Yes, also outside of the bridge is not playable, obviously". On "the camera comes closer as people shrink": "sure".
Earlier, 2026-12-19: FEAT.673 (crowds on a small area) and FEAT.672 (narrow bridge decks).

Outcome: fighters keep to the same floor as bystanders. Everyone fits on it: closer first, then in files, then smaller with no fixed 75 percent floor (this replaces SMALLEST 0.75 of FEAT.673). The camera comes closer by as much as the figures shrink.
Depends on: none.
Constraints: whether a spot may be stood on is FigureFloor.allows() alone (figure.spot, FIX.806). The player shrinks with the rest. The player's own hand on the zoom wins, as today (CombatCamera).

Plan: [combat track](../../../plan/combat-track.md)

## Acceptance

- 26 on a deck 2.0 wide, standing and fighting, on the map and from the eyes: nobody off the deck, nobody inside another.
- 26 on a ramp 3 wide: nobody off it.
- No fighter stands in a prop or a doorway.
- Size and zoom change gradually and return when the crowd leaves.
- A room with few people looks as before.

## Validation

Test-only checks: crowd_smoke and fight_wells_smoke (26 on a deck 2.0 wide and a ramp 3 wide, props and doorways, size there and back), combat_smoke (the camera's zoom). Deeper: bridge_deck_crowd_smoke on the real map.

## Decisions and evidence

- Measured 2026-12-24: deck 2.0 wide, 16 to 18 of 25 touch or share a spot at 0.75; ramp 3 wide, 13 of 25 fighters off it, 4 wide 9; four things on the floor, a fighter in each of four spots.
- Cause, read in code: RoomOccupantsFight.clear() asks only other fighters and stairwells. WALL_MARGIN 1.0 a side leaves a 2.0 deck a single line. fit_pitch() counts floor spots and not what fighters, the group and its shadow take. Walker.fit_to_room() takes the crowd's size out of the camera's.
- Outdoor rooms without a zone use a circle of 4.0 and a strip to each exit, not measured from the drawn ground. Whether ramps and ledges need a measured zone is open.

## Handoff / resume

Updated: 2026-12-24, Europe/Berlin
Commit: none
Implemented: none
Validation: none
Next action: pick up in the order of the plan
Blockers / unverified: the open points above

## Independent review 2026-12-24 · aa476316897b · indemma-reviewer (fresh agent)

- reviewer: indemma-reviewer (fresh agent)
- model: opus
- day: 2026-12-24
- sha: aa476316897b
- verdict: land
- check: crowd_smoke, fight_wells_smoke, combat_smoke, bridge_deck_crowd_smoke
- source: storage/topics/crowd-review-1224/review-757.md (independent, fresh context; LAND)
- recorded_by: 2ece7520-b2f5-598d-a6fa-ca017a4c0762

## Review findings left open

Findings of the FEAT.757 review, 2026-12-24, none blocking. (1) An outdoor ramp or ledge without a measured zone can still have people off it: ticket FEAT.768. (2) room_occupants_crowd.gd:23-28: after a fight the size stays down while nobody leaves (deck 1.4, 26 people: 0.95 though 1.00 fits). (3) few_as_ever in crowd_smoke compares the new layout with itself; real bridges are tested with 14 standing, not 26. (4) 52 in pairs on a 2.0 deck: about 0.1 s once on entry or view change. (5) A floor with no legal place repeats the full search at each relayout. (6) RoomOccupants.spot_count() is dead code; mount bodies are not checked against other bodies; first person mid-fight saves the fight's zoom as the player's (camera_controller.gd:784, older than this ticket).
