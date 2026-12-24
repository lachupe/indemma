---
id: "FIX.1640"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "Playing area"
verification: {"test": "44 in the room, 12 leave: all 32 left have a figure; a look with nothing changed moves nobody; the count of the undrawn shows and goes"}
topic_plan: "docs/plan/combat-track.md"
fast_check: "crowd_smoke"
deep_check: "fight_wells, room_chars, creature_entrances, riding, group_figures, occupant_spots smokes"
stage: "handed-over"
branch: "fix/1640-everyone-drawn@af0f2ee6039dc250be9cd61c7619f228c9e12d4d"
worktree: "mume3d-combat"
stage_note: "ready for coordinator, no bake"
assignment: {"session": "2ece7520-b2f5-598d-a6fa-ca017a4c0762", "name": "Playing area", "machine": "archalpha", "worktree": "mume3d-combat", "branch": "fix/1640-everyone-drawn@af0f2ee6039dc250be9cd61c7619f228c9e12d4d", "started": "2026-12-24T18:33:04Z"}
implementers: ["2ece7520-b2f5-598d-a6fa-ca017a4c0762", "Combat", "Playing area", "indemma-fixer (worker agent)"]
review: {"reviewer": "indemma-reviewer (fresh agent)", "model": "opus", "day": "2026-12-24", "sha": "af0f2ee6039d", "verdict": "land", "check": ["crowd_smoke", "room_chars_smoke", "fight_wells_smoke", "room_card_smoke", "free_travel_smoke", "hud_on_change_smoke"], "source": "storage/topics/crowd-review-1224/review-1640.md (independent, fresh context; LAND on the second look)", "topic": {}, "recorded_by": "2ece7520-b2f5-598d-a6fa-ca017a4c0762"}
---

# FIX.1640 — Figures past the 36th stay invisible after others leave; a look makes the crowd forget its places
## Goal and scope

Request: found in the crowd review the user asked for on 2026-12-24; confirmed as part of the combat track the same day ("Add new track for all of this - combat").

The user, 2026-12-24, on the 36 figures drawn at most:
> We need some sort of indicator, that there is more. This would be a rare case, but it did happen.
> I actually think there is now some kind of limit, but previously there was none.

Outcome: everyone MUME lists gets a figure as soon as there is room for one, and a look at the same room moves nobody who has not changed.
Depends on: none.
Constraints: decide with a measurement whether the limit of 36 stays; 13 against 13 all mounted is 50 figures besides the player and his mount.

Plan: [combat track](../../../plan/combat-track.md)

## Acceptance

- 44 in the room, 12 leave: all 32 left have a figure.
- 13 against 13, all mounted: everyone is drawn.
- Whenever fewer are drawn than MUME lists, the game shows how many more there are ("+8 more") and it goes when all are drawn.
- A look in a fight with nothing changed moves nobody.

## Validation

Test-only checks: crowd_smoke (more than the limit in the room, some leave, everyone left has a figure; the count of the undrawn), room_chars_smoke (a look at the same room is a restatement, another room a reset), fight_wells_smoke (a look in a fight moves nobody). tools/crowd_probe.gd before and after for the cost of the limit.

## Decisions and evidence

- Measured 2026-12-24: 44 in the room, 36 drawn; 12 leave, 32 in the room, 24 drawn. All mounted: 50 in the room, 36 drawn.
- Cause, read in code: add_occupant() returns at SLOT_COUNT and nothing asks again when one leaves.
- Unverified: whether MUME itself now limits how many can be in a room or a fight (the user thinks so).
- Decided 2026-12-24 by the coordinator (session Combat), not by the user: the limit is 52 figures (`RoomOccupants.DRAWN_MOST`), because 13 against 13 all mounted needs 51. The 1.5x rule set before was a guess; the absolute cost is acceptable.
- Measured 2026-12-24 at afdd865a4d on the rented machine, headless, 10 rounds, pooled medians, 36 -> 52: set_viewer 5.20 -> 7.50 ms (1.44x), relayout with everyone moved 3.20 -> 4.73 ms (1.48x), relay_view 5.23 -> 7.42 ms (1.42x), relayout with nobody moved, as at each fight change, 1.55 -> 2.74 ms (1.77x), frame 0.66 -> 1.09 ms (1.67x). Rendered frame, 3 rounds on a busy machine at 803e45b871: 1.0-1.1x.
- Read in code, not measured: a look brings Room.Info and a Set, which rebuild() answers with forget_places().

## Handoff / resume

Updated: 2026-12-24, Europe/Berlin
Commit: none
Implemented: none
Validation: none
Next action: pick up in the order of the plan
Blockers / unverified: the open points above

## Low findings left open by the FIX.1640 review, 2026-12-24

N1 room_occupants_drawn.gd: with more than 52 listed, picking late-listed opponents in turn can fade each out and in. N2 combat_director.gd on_picked(), pick_opponent(): '+N more' can be one off until the next room, group or panel event. N3 inventory.gd: the people list keeps its old row order after an order-only look; the command sent is right. N4 room_chars.gd _looked stays set after a Room.Info with no Set: a fresh corpse may fade in 0.6 s, not 1.8 s. None blocks FIX.1640; to be settled with FEAT.756, which changes the same files.

## Independent review 2026-12-24 · af0f2ee6039d · indemma-reviewer (fresh agent)

- reviewer: indemma-reviewer (fresh agent)
- model: opus
- day: 2026-12-24
- sha: af0f2ee6039d
- verdict: land
- check: crowd_smoke, room_chars_smoke, fight_wells_smoke, room_card_smoke, free_travel_smoke, hud_on_change_smoke
- source: storage/topics/crowd-review-1224/review-1640.md (independent, fresh context; LAND on the second look)
- recorded_by: 2ece7520-b2f5-598d-a6fa-ca017a4c0762
