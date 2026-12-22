---
id: "FEAT.499"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
closed: "2026-12-18"
---

# FEAT.499 — Capture: #cam way up|down aims the eyes at a way's opening in the room
## Goal and scope

The capture console's `#cam way up|down` (and the view spec `name:ROOM:way:up|down`) puts the eyes on the room's own way up or down,
aimed at its opening: RoomWays.hatch()'s centre in the way's frame (facts.json way.lid, the outline the throat is built on). `#cam look`
finds only FarWays' way out to another storey, so the 2026-12-03 ways retakes could not aim at a way's opening (22 of 46 failed with
"no look down in room N"). Owned path: tools/lib/capture_console.gd (way_spot()). Tool only; nothing the game runs.

Fact and owner: way.lid (tools/found_gd/ways/room_ways.gd:hatch), read only.

## Acceptance

- A view `NAME:ROOM:way:down` of a room with a built way down makes a picture with the opening in the middle of the frame.
- A room with no way built there answers "no way DIR built in room N" (no picture), as `look` does.

## Validation

The FIX.795 step 5b retake capture (way views of the trial's rooms). On fix/way-openings-795-ab.

## Decisions and evidence

The Coordinator, 2026-12-03: "yes. File the ticket and build it small ... It's for every future way check."

## Current work 2026-12-15

The capture console change merged in `6a8066e238`. Check both a centred opening and the no-way result against the two acceptance cases.

## Answer 2026-12-17

The question: Landed and never pictured: is it right when you try it in the game? (The user, 2026-12-16: "Yes, do as you said, close and put stuff on acceptance tab.")

The user's words (status board answer 05d28befd244, 2026-12-17 23:07):

> close
