---
id: "FEAT.754"
kind: "feature"
status: "open"
priority: "P1"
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

## The user's words 2026-12-25

Important, align with house kit sessions. I placed some tickets about square entrances and exits of the caves. And sometimes round stones or doors covering them. Has anyone started the work to fix this? I for example am ok with adding some sort of mine equipment holding the square exit. THis will make it look more natural. Found the same night (session Fixes): nobody works on the square outline. The timbered opening is already a piece of the game (assets: Way_Mine_Timber_Opening, src/runtime/rooms/way_openings.gd way_timber) but only ways up and down that climb through a wall in a mine take it, never a level exit; trw_timber_supports is a second shoring model. The words above allow a timber frame at a square opening and so revise ADR 0083 (no placed frame or archway object in caves) for that case; the ADR is to be written with the work. Open, asked of the user: timbers in every cave, or only where people dug, with a rough rock edge in natural caves. Neighbours: FIX.1239 (leaf fits its opening, refix branch), FIX.1676 (cave joins, two branches not landed), FIX.1351 (rolling stone clear of its gap, landed 2026-12-22; its mossy look open), FEAT.776 package 2 (mines).

## Note 2026-12-25

Taken by the orc caves session (FEAT.776) for all caves, built with the mines package after FIX.1676 lands; nothing started. Proposal: the cave shell cuts a rough rock edge everywhere (one owner, ADR 0212), timber posts and a cap beam are dressing on top where the user wants them. Hidden ways get neither until known. Waits for the user's answers: where timber goes (asked by Fixes), and whether this goes before the 24 December order.
