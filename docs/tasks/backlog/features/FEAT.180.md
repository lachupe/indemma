---
id: "FEAT.180"
kind: "feature"
status: "open"
priority: "P2"
area: "props/readings"
renamed_from: []
owner: "unassigned"
---

# FEAT.180 — FEAT.126 rr-8: a full fresh reread of whole rooms with a refined prompt
## Goal and scope

A full fresh reread of whole rooms (discovery, not only judging the first reader's items) with a refined prompt built
from rr-7's lessons (FEAT.126). One pass covers every room's props, feature rows and exits in closed fields
(kind, material, make, size, state, n, amount, place incl. `far`, verdict), replacing rr-6 + rr-7 as the props source.

Lessons from rr-7 to build the prompt from:
- The scope gap: rr-7 left out feature rows whose registry decision is `draw`, so "foliage from the deep forest
  running eastwards" stood a tree in Mirrormere (fixed by the rows reread, branch feat126/reread-rows).
- Far-off and negated lines ("no trees grow here", a forest seen beyond) must come out `far` or not a prop.
- Amounts (one, few, many, covers) belong in the same pass, not a second reread.
- Material and side agreement with a hand check was only 74-79 %: sharpen those rules and examples.

## Acceptance

- Priced first (trial on a stratified sample, cost per room) and the price accepted by the user before the full run.
- One layer answers every room's props, rows and exits; the props bake reads it with no rr-6/rr-7 fallbacks left.

## Validation

The props bake tests (tests/test_props_bake.py), tools/props_reread.py check, a 20-room eyeball sample.

## Decisions and evidence

- 2026-11-01, the user: wait for the next API grant (about $100, a week from now), then price it first.

## Handoff / resume

Updated: 2026-11-01
Commit: none
Implemented: nothing yet
Validation: none
Next action: when the grant comes, write the rr-8 prompt and price a trial
Blockers / unverified: waits for the API grant
