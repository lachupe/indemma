---
id: "FEAT.913"
kind: "feature"
status: "parked"
priority: "P3"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {}
---

# FEAT.913 — Equipment switching: weapon classes, two-handers with shields, and any kind of bag
## Goal and scope

Request (the user, 2026-12-30): "So, we need equipment switching functionality. The problem is - everyone did it in a different
way. Some put it things in the backpack, some dont." Then: "Make an extra topic in track client. Topic equipment Write down all
findings, close for now, i guess".
Outcome: one press changes weapon and shield rightly for any weapon class, wherever the player keeps things and in any kind of bag.
Findings, the comparison with Khazdul and the three ways to build it: [Equipment](../../client-language/equipment.md).
Constraints: the user, 2026-10-15 (FEAT.38): "there is no separate swap mechanism. The client provides aliases". ADR 0481.
Changing that needs the user's word.

## Acceptance

- Draft, to be agreed when the topic reopens: one press goes from one-hander with shield to two-hander and back.
- The same aliases work with a backpack, a satchel, a sack, or things carried loose.
- A player's own short aliases win. No weapon is changed without a press.

## Validation

None yet. First the live checks listed at the end of the findings.

## Decisions and evidence

- 2026-12-30: MUME's weapons carry class keywords (`sweapon`, `tweapon` ...), so aliases by class need no variable.
- Proposal, not decided: ship long-named aliases by class first.

## Handoff / resume

Updated: 2026-12-30
Implemented: nothing, findings only.
Next action: none while parked. On reopening, ask the user which of the three ways.
Blockers / unverified: the class keywords have not been tried live in today's MUME.
