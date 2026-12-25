---
id: "FIX.1368"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "A made-up front on water with another room's land behind it is seated in its own water room"}
topic_plan: "self"
fast_check: "the rule test on the made-up case in Acceptance"
deep_check: "bake verification of the landing package"
implementers: ["920c6d17-8ad0-4929-8bcc-6df922eaad44", "Mapedit workers session", "Mapedits"]
landed: "c526d13d126b 2026-12-24"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# FIX.1368 — A house over the water stands on its side line and over the lawn behind, not inside its water room
## Goal and scope

Request, the user's words:

- MAPEDIT.840, 2026-11-15, at 21446:
  > 21446 is broken as a miniature, at least it has no walls. May be make it an instance. Its placed properly
- MAPEDIT.840, 2026-11-20, at 21446:
  > It is placed, but should be more central in the room. like eastern side, but more center of the eastern side

Outcome:

Let a front that stands on the water, with no seat beyond its line, be seated in its own water room. This must be squared with ADR 0163, which says a house stands outside its doorway and refuses a hand `inside`.

Area: fronts / water. Priority: asked again on 2026-11-20.

### Symptom

21446:east in `mouth_seats.json` is 11.37 x 12.8, `on_water` true, not laid, with no `inside`. The cell behind it is the Shining Lawn 21725.

### Cause

"Proven" means a function was run or the baked data shows it. "Read" means the code only. "Inferred" means neither.

- Read: `inside_strip()` in `bake/planes/building_fronts.py` refuses a seat in the room because there is water under the model, also for a house whose words put it on the water.
- Read: the `on_water` branch (about line 630) then keeps the full size on the side line. The hand keys are along, width, depth and drop, so no hand line can move it in.

## Acceptance

- Made-up case: a front on water with another room's land behind it is seated in the water room.
- The boathouse stands on the middle of the east side of 21446, with nothing over 21725. North, south and west stay open.

## Validation

A rule test on the made-up case above; the rooms on pictures after the bake.
Capture lines:

```
boathouse:21446:side:east
```

## Decisions and evidence

- Map edits: MAPEDIT.840
- ADR 0163.

## Handoff / resume

Updated: 2026-12-21
Commit: none
Implemented: nothing (filed while covering all open map edits)
Validation: none
Next action: refine and route, then a fixer
Blockers / unverified: see the proof levels under Cause

## Finding 2026-12-23 (Mapedits)

On hold, waiting on the user's choice of size. The first fix (db81b34d5c, not handed over) has no effect on 21446:east: the walkways 21445-21446 and 21446-21790 cross the seat. Computed on shipped data (corridors.bin of 10-29), today 11.37 x 12.8 on the side line, reaching over 21725: at the middle of the east side inside the room 4.22 x 4.75 with the same proportions, or 9.97 x 4.75 with another shape; 2 units south of the middle 6.0 x 6.75 with the same proportions. Full size at the middle without touching 21725: none.

## The user, 2026-12-23: the elven boathouse model

Asked how the boathouse at 21446 should stand (as it is, or half size inside), the user wrote: "IS it the elven boats house near lorien?", then "Then it has to get that elven boatshouse model, we generated it specially for this place", then "I do not care what says what - this place, this room - make it use that model". The model is assets/props/meshy-icons/Hythe_Boathouse_Elven.glb (building:hythe-boathouse-elven), 21446 east into 21921. How it stands (size, inside or on the side line) is still not answered.

## Pictures 2026-12-23

Taken on main 9622e3a4d8 (<storage>/mapedit-batch/1223/pictures/boathouse/pics): the elven boathouse model stands at 21446 east. Wrong beside it: a wooden field gate and stacked stones across its river front (edge 21446:east|21921:west, closure kind stone by 21725 and 21921, no door on the map); grass grows through its floor. Size asked: the model's own 8.49 x 9.56 or as drawn 11.37 x 12.8.

## Answer 2026-12-23: smaller

Asked which size the elven boathouse at 21446 should have (its own 8.49 x 9.56, recommended, or 11.37 x 12.8 as drawn), the user wrote: "It must be smaller, right? it's a squeezed in room on the western side of the room". Read as: smaller, standing at the western edge of 21725 Shining Lawn, between the river and the lawn.

## Work 2026-12-23 evening

Branch mapedit/hythe-boathouse-1223. The model's own size (9.56 deep) still covers the lawn's standing spot 8 past the line: decided shallower (about 7 deep), by the user's words "squeezed in room on the western side of the room". The gate and stones came from the lawn's own west side 21725: its course goes. The land under the house is lowered to its floor. 97 houses on dry land have a second way's course on their front line too (list: <storage>/mapedit-batch/1223/reports/boathouse-1368.md): not changed, not judged.

## Independent review 2026-12-23 · 79881bbbedd5 · independent Opus review, two rounds

- reviewer: independent Opus review, two rounds
- model: claude-opus-5-6
- day: 2026-12-23
- sha: 79881bbbedd5
- verdict: land
- check: test_building_fronts.py
- remaining: bake, pictures of 21446 east and 21725 west
- source: <storage>/mapedit-batch/1223/reports/review-1368.md
- recorded_by: 920c6d17-8ad0-4929-8bcc-6df922eaad44

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
