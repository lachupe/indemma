---
id: "FIX.1228"
kind: "fix"
status: "needs-verification"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"visual": "Hand side line mapedit1119-havens-rocky-crag (1619 E) lays cleanly instead of hand_unlaid"}
topic_plan: "self"
fast_check: "Focused side_pieces hand-line rock fit test"
deep_check: "quick_gate --landing + bake"
implementers: ["agy-ca702afd"]
landed: "884d48dfef15 2026-12-19"
stage: "shots"
branch: "fix/1228-havens-rocky-crag-hand-line-1219@884d48dfef"
stage_note: "Verifier \u00b7 visual \u00b7 Hand side line mapedit1119-havens-rocky-crag (1619 E) lays cleanly instead of hand_unlaid \u00b7 capture --queue"
---

# FIX.1228 — Hand side line 1619 E (mapedit1119-havens-rocky-crag): no rock kind of its family fits its band, held hand_unlaid
## Goal and scope

Request: split from FIX.843 (2026-12-17, old bugs batch 16). FIX.843's own case (12379 north under 119686's way) is taken in
the bake (bake-kept 20261217-131323 hand_receipts.json: `mapedit470-forglanduin-north 12379 north side_line taken`); the
other case named in it stays: the hand line `mapedit1119-havens-rocky-crag` on 1619 east (and its pair 1618 west) answers
`waiting: unlaid: nothing of its family fits` in every bake since FIX.799 E4, and the side stage holds it `hand_unlaid`
(bake/side_pieces/hold_proofs.py HOLD_TICKETS, now naming this ticket).
Outcome: the hand line's own family (rock) seats on 1619 E, or a rule answers why its band takes none; the hold goes.
Constraints: Fable's call C, 2026-12-03 ("we never drop a hand line"; its family or nothing); ADR 0216.

Fact and owner: side.what_stands (bake/side_pieces/side_compose.py); hand.receipt (bake/inputs/hand_receipts.py note()).

## Acceptance

- The bake's hand_receipts.json reads `mapedit1119-havens-rocky-crag 1619 east` taken or moved (with its reason), not waiting.
- No `hand_unlaid` hold left (hold_proofs.HOLD_TICKETS loses the reason).

Capture rooms: 1619, 1618

## Validation

Side stage trial on the branch; tests/test_side_holds.py and tests/test_side_hand.py; the batch bake's side report.

## Decisions and evidence

- FIX.843 slice 2026-12-16: "This fix does not seat their family (the old branch's trial still read 1619 E "not": no rock
  kind fits its band), so the hold still proves a real case; it goes when that case is solved."
- FIX.793 (frames T0): "1618 W / 1619 E (FIX.843's hand line mapedit1119-havens-rocky-crag: its family alone ...)".

## Handoff / resume

Updated: 2026-12-17 CET
Commit: none
Implemented: filed; the hold names this ticket
Validation: none
Next action: read which rock kinds side_compose offers the band of 1619 E and why none fits
Blockers / unverified: none
