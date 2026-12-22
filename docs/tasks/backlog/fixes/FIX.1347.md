---
id: "FIX.1347"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "Big Stabilization"
verification: {"scenario": "A room stated dry has no water and is a bank for a bridge"}
topic_plan: "self"
fast_check: "The made-up case of the acceptance as a rule test"
deep_check: "The ticket's rooms after the bake or in play"
implementers: ["509f6c5f-7a9a-40b3-b8cd-0c577d46a8f3", "Big Stabilization"]
stage: "in-progress"
branch: "fix/1347-stated-dry-1222"
worktree: "mume3d-f1131"
assignment: {"session": "509f6c5f-7a9a-40b3-b8cd-0c577d46a8f3", "name": "Big Stabilization", "machine": "archalpha", "worktree": "mume3d-f1131", "branch": "fix/1347-stated-dry-1222", "started": "2026-12-22T01:33:02Z"}
---

# FIX.1347 — Rooms whose words say dry land or a dry bed are still laid as water, and a bridge gets no bank there
## Goal and scope

Request, the user's words:

- MAPEDIT.548, 2026-11-09, 119632 Dried-up Ford on the Stream:
  > this is a ford, dried up ford, not full blown river as it is rendered
- MAPEDIT.1338, 2026-12-01, 11897 Before a Wooden Bridge:
  > the fence south should cover the WHOLE side. The room must be like 0.5 - 1 m HIGHER and not covered by the water
- MAPEDIT.1105, 2026-11-20, 11924 Bridge across the Mitheithel:
  > the bridge needs some landing into the room it goes in. Right now it just hangs there
- MAPEDIT.1105, 2026-12-01, at 11924:
  > The terrain of the eastern room need to be raised, then the bridge will make landing on the eastern side
- MAPEDIT.1106, 2026-11-20, 11897 Before a Wooden Bridge:
  > to previous ticket. landing to this room, It should be lifted a bit, water removed and bdige got to lead to it.
- MAPEDIT.1106, 2026-12-01, at 11897:
  > Still not done, files another ticket too

Outcome:

- Give a room's water one stated answer, "dry", that `water_room()` asks before the terrain, from the reading and from a hand line.
- A bank that is dry by that answer is a bank for `deck_banks()`.
- Which rooms become dry is a list to read before landing, not a word rule to trust blind.

Area: land / water. Priority: four tickets, two of them asked again.

### Symptom

- 119632 Dried-up Ford on the Stream and 11897 Before a Wooden Bridge both stand in `water.json` among the reaches, rooms and bodies.
- 119632 was wet over 50 of 64 points in the note of 2026-12-01. Its words: "this place must once have been a ford when the river was in full flow".
- 11897 is water reach 2709, kind shallow, level 1.0439, which is its own floor. Its words: "a grassy peninsula, extending into the waters of the Hoarwell".
- The deck of 11924 has no landing on 11897.

### Cause

"Proven" means a function was run or the baked data shows it. "Read" means the code only. "Inferred" means neither.

- Proven in the data: both rooms are water bodies.
- Read: `bake/land/water_rules.py:85` `water_room()` decides by `natural` or by the terrain (SHALLOW). `readings_water.json` holds only a current's pace and waterfalls, so neither a reading nor a hand line can say "dry".
- Read: `bake/land/settle.py:322` `deck_banks()` skips a bank that is water, so the deck's end is never fitted to 11897.

## Acceptance

- Made-up case: a SHALLOW room stated dry between two water rooms has no reach, and a deck from it is fitted to its ground.
- 119632 shows a dry stony bed with at most a trickle, the road crosses it east to west, and the banks stay.
- No reach in `water.json` names 11897, and each end of deck 11924 lies within one step (2.4) of its bank.
- The list of every room that turns dry is in the ticket.

## Validation

A rule test on the made-up case above; the rooms on pictures after the bake.
Capture lines:

```
dry-ford:119632:orbit:180:0.8:30
before-wooden-bridge:11897:orbit:200:0.6:40
mitheithel-bridge:11924:side:north
before-wooden-bridge-eyes:11897:eyes:270
```

## Decisions and evidence

- Map edits: MAPEDIT.548, MAPEDIT.1338, MAPEDIT.1105, MAPEDIT.1106
- FIX.798 lists "the room's ground dry" for 11897 and waits for its picture. If that picture fails, join this ticket to it. FIX.444 had the dry ford and was closed unverified.

### Finished edits that wait for this

HS.1063 raises 11897 in the tharbad-eregion batch. Until this fix it probably raises the room's water with it.

## Handoff / resume

Updated: 2026-12-21
Commit: none
Implemented: nothing (filed while covering all open map edits)
Validation: none
Next action: refine and route, then a fixer
Blockers / unverified: see the proof levels under Cause
