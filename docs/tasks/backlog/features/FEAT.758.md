---
id: "FEAT.758"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "ad9bcf0a-1fcb-512e-b5d0-e8c6036e593c"
verification: {"scenario": "crowd_smoke kind_areas: a kind that left or fought returns to its area; one who returns stands where MUME counts him; left to right is MUME's order"}
topic_plan: "self"
fast_check: "tests/crowd_smoke.gd"
deep_check: "crowd_smoke, creatures_smoke, bridge_deck_crowd_smoke, fight_wells_smoke, combat_smoke"
review: {"reviewer": "indemma-reviewer (fresh context)", "model": "opus", "day": "2026-12-25", "sha": "f8dfc87cc4ae", "verdict": "land", "check": ["crowd_smoke"], "remaining": "confirm live whether MUME ever lists an unknown enemy without an article (*orc*); the look in a real room is unseen", "source": "storage/topics/crowd-review-1224/review-758.md", "topic": {}, "recorded_by": "ad9bcf0a-1fcb-512e-b5d0-e8c6036e593c"}
implementers: ["ad9bcf0a-1fcb-512e-b5d0-e8c6036e593c"]
stage: "handed-over"
branch: "feat/758-kind-areas@f8dfc87cc4ae03a7cc20325cf0091070647356d9"
worktree: "mume3d-combat758"
stage_note: "Reviewed (LAND) and gate on the tip; no bake. Live: confirm how MUME lists unknown enemies"
assignment: {"session": "ad9bcf0a-1fcb-512e-b5d0-e8c6036e593c", "name": "ad9bcf0a-1fcb-512e-b5d0-e8c6036e593c", "machine": "archalpha", "worktree": "mume3d-combat758", "branch": "feat/758-kind-areas@f8dfc87cc4ae03a7cc20325cf0091070647356d9", "started": "2026-12-25T19:00:50Z"}
---

# FEAT.758 — Areas by kind in a room: dwarves return to the dwarves' area, order inside it stays MUME's
## Goal and scope

Request (the user, 2026-12-24, in the crowd review), on remembering places:
> This actually may be useful. Though breaks some game concepts of "who is first in the room"
> hit 1.elf hits the first elf. If we remember where Borin, Torin, Shmorin used to stand, we will not realize whom we will hit with 1.dwarf
> Got to think about it. May be we need to remember the area, where dwarves stand, area where orcs stand etc.

The user's answer, 2026-12-24: "Yes, remember areas by kind, place fighters in lines".

Outcome: a room remembers the area of each kind, never a person's spot. Inside the area they stand left to right in MUME's order, so the leftmost dwarf is always 1.dwarf.
Depends on: FEAT.756 (sides decide the halves the areas lie in).
Constraints: MUME's order (RoomChars.order) decides the place inside an area. No personal spot is ever remembered.

Plan: [combat track](../../../plan/combat-track.md)

## Acceptance

- The dwarves leave and come back: they stand in the same area.
- Torin leaves and comes back: he stands where MUME now counts him.
- Among those of a kind standing in their area, left to right is MUME's order.

## Validation

Not chosen yet: a fast headless smoke on made-up floors per acceptance line, set with tools/task_index.py route at pickup.

## Decisions and evidence

- Measured 2026-12-24: four leave and return in another order: three of them 4.5 to 8.2 from their old places.
- Players are grouped by their own name today, so players have no race area; whether MUME's text gives an enemy player's race is to be checked.
- Unverified live: that a newcomer is counted last (RoomChars.ARRIVALS_FIRST).
- Fighters stand in lines (FEAT.756); the areas hold for everyone else.
- A kind split between front and back line breaks one left-to-right order. The user, 2026-12-24: "This is true. We might add some 1. 2. where required next to the name, but keep it as is until i actually will fight a bit". So no numbers on nameplates now; the user decides after fighting with the lines.
- If numbers come, the user, 2026-12-24: "Well, if there are equally named mobs - fine. If there is a group fighting, everyone keeps their number in their head. But 1.Legolas 2.Gandalf makes no sense". Corrected the same day: "No need to just limit it like this. Sometimes two players of the opposite side may enter your room, both unknown and without warpoints. Both seen as *orc* and *orc* They may get numbers. And then we may add some sort of number, or who is first designation later." So the rule is the shown name alone: figures that share one may get a number or a "first" mark, mobs and players alike; a name only one figure has gets none. The number is the one MUME counts (RoomChars.target_for()).

## Handoff / resume

Updated: 2026-12-24, Europe/Berlin
Commit: none
Implemented: none
Validation: none
Next action: pick up in the order of the plan
Blockers / unverified: the open points above

## Independent review 2026-12-25 · 9911c7482c33 · indemma-reviewer (fresh context)

- reviewer: indemma-reviewer (fresh context)
- model: opus
- day: 2026-12-25
- sha: 9911c7482c33
- verdict: land
- check: crowd_smoke
- remaining: confirm live whether MUME ever lists an unknown enemy without an article (*orc*); the look in a real room is unseen
- source: storage/topics/crowd-review-1224/review-758.md
- recorded_by: ad9bcf0a-1fcb-512e-b5d0-e8c6036e593c

## Independent review 2026-12-25 · f8dfc87cc4ae · indemma-reviewer (fresh context)

- reviewer: indemma-reviewer (fresh context)
- model: opus
- day: 2026-12-25
- sha: f8dfc87cc4ae
- verdict: land
- check: crowd_smoke
- remaining: confirm live whether MUME ever lists an unknown enemy without an article (*orc*); the look in a real room is unseen
- source: storage/topics/crowd-review-1224/review-758.md
- recorded_by: ad9bcf0a-1fcb-512e-b5d0-e8c6036e593c
