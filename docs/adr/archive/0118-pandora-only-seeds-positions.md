# 0118 — Pandora only seeds positions: nothing holds, masks, skips or tests against Pandora data
Status: superseded by 0471
Date: 2026-11-01   Decided by: the user
Tags: pandora, layout, tests, readings

## The user's words
> pandora was just seeding positions! Seeding, not holding

## Context
On 2026-11-01 the height pass was found still skipping readings in Pandora-placed areas ("held").

## Decision
- Pandora data (`data/world/pandora_areas.json`, `pandora_match.json`, the other Pandora tables and the areas' masks) gives a
  first position and nothing more; readings, hand edits and solves move it freely.
- No bake rule holds or freezes rooms because they lie in a Pandora area; no reading is skipped there; no verify check or test
  requires Pandora's positions; no layer treats Pandora as authority.
- Code or a brief that treats Pandora as fixed, an anchor, a mask or ground truth is removed or flagged; workers' briefs are
  checked for "held" or "shipped area" logic tied to Pandora.

## Why
The user had said it several times; the hold was still in the height pass.

## Consequences
Refines [0020](0020-pandora-layer-applied-and-done.md). Heights still follow [0005](../0005-pandora-z-is-an-order.md) and
[0119](0119-relief-reading-is-the-height-prior-everywhere.md).

## Sources
The coordinator's notes, 2026-11-01.
