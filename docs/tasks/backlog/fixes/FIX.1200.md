---
id: "FIX.1200"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
---

# FIX.1200 — A pier's way down is the ladder its words name beside the deck, never a stair well hanging under it into the water
## Goal and scope

Request: the user, about the pier 110713 (MAPEDIT.1409): "this concrete squarew block as exit down is strange here. ladder would be better".
Found by FIX.1192's refinement (<storage>/ticket-analysis-1216/way-1192.md): the "square block" is the throat of a stair well (the Well mesh, 4.70 x 3.71 x 1.80) hanging under the deck into the water. The bake turned the ladder the room's words name into stairs through the deck ("no support"); ADR 0228 asks for a ladder beside the deck.
Outcome: a way down from a pier or deck over water is the ladder its words name, standing beside the deck; never a stair well through the deck.
Depends on: FEAT.272 (ways drawn from words), FIX.1192.
Constraints: ADR 0228; ADR 0212; bake only, needs a bake.

Fact and owner: the way's kind (ways drawn from words): look up with tools/facts.py who when work starts.

## Acceptance

- A rule test: a vertical way whose words name a ladder is never drawn as a stair or well; a way down from a deck over water stands beside the deck.
- 110713 shows a ladder beside the pier.

## Validation

Unit test on a synthetic pier; a picture of 110713 after the bake.

## Decisions and evidence

Filed 2026-12-16 by the Stabilization session from FIX.1192's refinement. Duplicate check: task_index.py find "pier ladder", "ladder beside the deck", "stair well under deck", "110713": no open hit (FEAT.272 is the broad feature).

## Handoff / resume

Updated: 2026-12-16 CET
Commit: none
Implemented: nothing
Validation: none
Next action: find where the bake turns the named ladder into stairs ("no support") and let a deck's edge support the ladder
Blockers / unverified: none
