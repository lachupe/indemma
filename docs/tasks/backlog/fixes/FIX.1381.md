---
id: "FIX.1381"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "A pit in a cave room with a free middle is not hidden under the wall's rock"}
topic_plan: "self"
fast_check: "The made-up case of the acceptance as a rule test"
deep_check: "The ticket's rooms after the bake or in play"
implementers: ["509f6c5f-7a9a-40b3-b8cd-0c577d46a8f3", "Big Stabilization"]
user_word: {"quote": "If the ticket is old, before the cave reshaping or during it - close.", "day": "2026-12-29", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-29"
---

# FIX.1381 — A cave's pit always goes in the corner, where its arrow is lost under the wall's rock
## Goal and scope

Request, the user's words:

- MAPEDIT.1260, 2026-11-28, 118893 Above a Dark Pit:
  > the arrow down disappeared below the rock, most of the time, because the exit from D did not reach out far enough up
- MAPEDIT.1260, 2026-12-01, at 118893:
  > Still exactly the same is happening

Outcome:

Let a shell way down stand away from the wall when the corner hides it. A hand line cannot do it: `bake/ways/placed_ways.py:190` then skips the shell's own cut.

Area: ways down. Priority: asked again on 2026-12-01.

### Symptom

118893's hole is 2 x 2 at [4.1, 4.1], between its two ways, north and east. The room's middle is free. Picture: `<keep>/finds/request-pictures/MAPEDIT.1260.webp`.

### Cause

"Proven" means a function was run or the baked data shows it. "Read" means the code only. "Inferred" means neither.

- Proven in the data: the hole's place.
- Read: `shell_placed()` in `bake/ways/shell_ways.py` takes a corner or the lower room's own spot, never the free middle.
- Inferred: the wall's rock leans over that corner.

## Acceptance

- Made-up case: a pit in a cave room with a free middle is not under the wall's rock.
- The hole and arrow at 118893 are seen from every turn of the play camera, and the shaft still meets 118896.

## Validation

A rule test on the made-up case above; the rooms on pictures after the bake.
Capture lines:

```
pit:118893:orbit:0:0.8:18
```

## Decisions and evidence

- Map edits: MAPEDIT.1260
- FIX.1192 (needs its picture; does not name this room), FIX.931 (buried arrows).

## Handoff / resume

Updated: 2026-12-21
Commit: none
Implemented: nothing (filed while covering all open map edits)
Validation: none
Next action: refine and route, then a fixer
Blockers / unverified: see the proof levels under Cause

## Correction 2026-12-22

Does not reproduce in the baked data at main bce1b9c746. The inferred cause (the wall's rock leans over the corner) is wrong today: rays through cave_shell.bin from 118893's arrow meet no floor, wall or rock top from any of 24 turns at tilt 0.8 (distances 18, 30, 52), 0.62, or the request picture's 28 degrees; the same point 3.5 further into the corner is hidden from all 24. Both complaints are older than 62a98e8a9e (12-06) and 5d222460cd (12-09); which change cured it is not proved. None of the 86 shell pits that show is hidden at tilt 0.8; 17 of all 325 shell ways down are at some zoom, none of them a pit. No code written. Next: pictures of 118893 at several turns, then the user's look. Not covered: formations, rim stones, side pieces. Plan: <storage>/topics/stabilize-1221/plans3/FIX.1381.md

## State 2026-12-22

Not reproduced on main bce1b9c746: of 24 camera turns at tilt 0.8 none hides 118893's arrow, nor any of the 86 cave pits (rays through the shipped cave_shell.bin). Both complaints are older than the shell rules that keep rock off arrows (62a98e8a9e, 5d222460cd). No code. Left: four pictures (<storage>/topics/stabilize-1221/shots/FIX.1381.views) after the 13:00 bake, then close on them.

## Closed as old 2026-12-29

Closed by the user's rule for faults reported before or during the cave reshaping (up to 26 Dec), not because a cure was proven. Not done: Only a look.. A fault seen again becomes a new ticket.

## Closed by the user, 2026-12-29

> If the ticket is old, before the cave reshaping or during it - close.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
