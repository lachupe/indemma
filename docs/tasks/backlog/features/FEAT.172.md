---
id: "FEAT.172"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
user_word: {"quote": "Close", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25 (pasted cities and instances list)", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# FEAT.172 — An L-shaped house as an instance's way in, along two sides of a room (a stable yard's buildings)
## Goal and scope

The user, 2026-10-31, at Way Station's Stable 113720 (MAPEDIT.229): "place like L shaped house in the northern west corner of the room. Wide one, west side and north sides are entrances, house takes W NW and N sides of the room, wide in west and north side, but not taking too much of the room".

An entrance model for an instance of a few indoor rooms: an L-shaped building along two sides of the outside room, with its doors on both wings.

## Acceptance

- A Portal model 'L house' that runs along two named sides of the room and leaves the rest open.
- Way Station's Stable 113720 shows it along its west and north sides (with MAPEDIT.228's instance).

## Validation

Not started; filed from the 2026-10-31 mapedit batch.

## Decisions and evidence

Related: FEAT.96 (entrance models), FEAT.124 (L-shaped bridges). Source: MAPEDIT.229.

## Handoff / resume

Updated: 2026-10-31
Commit: none
Implemented: nothing yet
Validation: none
Next action: design
Blockers / unverified: none

Review round 1 (the user, 2026-10-31, on the batch's review picture of the Wagon Trail 113719): "That's not how i wanted the houses to look. I want it to look like russian letter "Г". To occupie western and norther corners and be connected": ONE building, one wing along the room's north side and one along its west side, joined at the north-west corner; the rest of the room open. The stand-in drawn now (a small single house box north-west of the trail) is not it. MAPEDIT.229 stays open until this model exists.

Model request: `building:gamma-house-way-station` (new, P1) in docs/model-requests.md (2026-11-15)

## Closed by the user, 2026-12-25

> Close

Source: in chat to Orga Small, 2026-12-25 (pasted cities and instances list). Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
