---
id: "FEAT.754"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {}
---

# FEAT.754 — Cave openings and transitions look natural: no square holes, cave to tunnel and cave to room
## Goal and scope

Request: the user, 2026-12-24, on the off-screen picture 116313-side-west.png (Dreadful Cave, west side): "the opening is square, which is not very natural in the caves / mountains. We could in general improve such openings and transitions from cave to tunnel or from cave to even normal room".
Outcome: a way out of a cave is not a rectangular hole cut in a flat wall panel. Its edge is rock, and the change from cave to tunnel and from cave to a built room reads as one surface meeting another. The door leaf's fit is FIX.1239 and is not part of this ticket.
Depends on: FEAT.212 (the cave shell; its mouths become openings in it).
Constraints: ADR 0212 (one fact, one writer): the opening's outline has one owner.

Fact and owner: to look up (`tools/facts.py who`) at pickup.

## Acceptance

- 116313 west: no square outline; no flat panel around the opening.
- Cave to tunnel and cave to normal room openings: an irregular rock edge on the cave side, shown in one picture of each kind.

## Handoff / resume

Next action: refine at pickup (which openings, how many in the map).
