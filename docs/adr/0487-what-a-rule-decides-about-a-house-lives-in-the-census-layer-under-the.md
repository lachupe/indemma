# 0487 — What a rule decides about a house lives in the census layer, under the hand; the hand layer holds a person's lines only
Status: accepted
Date: 2026-12-21 (merge; the decisions date from 2026-12-03 and 2026-12-17)   Decided by: the user; the 2026-12-03 part by an adviser while the user was away, confirmed by the Coordinator
Tags: houses, models, hand, overlays   Tickets: FIX.797, FIX.850
Replaces: 0232, 0416

## Evidence
- 2026-12-03, the adviser's review: the rule-chosen model lines "are not hand choices".
- 2026-12-17, the user's choice: "Census layer (Recommended)", offered as "Move it to house_census.json, field by field. The merged result stays the same, so pictures should not change. Amends ADR 0232: the census layer gets a second writer and may grow."

## Decision
1. Every field a house rule writes (a model, a flag, a place) lives in `data/overlays/house_census.json`, right under the hand layer and over `readings.json`, with the hand layer's field names. (from 0232, 0416)
2. Field by field, a hand's value wins, then the census's, then the one chooser, which answers only where neither says. (from 0232)
3. The census file has one writing function, `write_census()` in tools/house_waves.py; tools/house_spaces.py writes through it. The census may grow. (from 0416) A line goes when the chooser reaches its look, a hand names a model, or its building becomes a place of its own. (from 0232)
4. The hand layer holds a person's lines only. A model line needs an answer to who chose it from a closed list (`by`, a MAPEDIT or FIX id, the user's words; never a rule's words), and `write_layer()` refuses one without it. (from 0232) It also refuses a rule's field (today `house_in_place`). (from 0416)
5. A move between the layers is made field by field: a person's fields stay on the hand line, the rule's go down, and the merged overlay is the same before and after. (from 0416)
6. "Hand-chosen" in 0216 means a person's line. A census line is a rule's and may be removed by the rule that owns it. (from 0232)

## Why
"The hand wins" must protect the user's choices, not a rule's output, and the pictures must not move meanwhile. (0232)

## Consequences
Still in the hand layer on 2026-12-17: the wave space lines and the join rows' `house_join` and `add`. Every reader of the hand layer's `spaces` alone must read the census under it first; that is a later slice of FIX.850, and the refused fields grow with it. (0416)

## Replaces
| ADR | Carried | Dropped, and why |
|---|---|---|
| 0232 | 1 to 4, 6 | "house_waves is its one writer" and "the census only shrinks": 0416. The counts moved: done. |
| 0416 | 1, 3, 4, 5, Consequences | Slice 1's counts: done. |
