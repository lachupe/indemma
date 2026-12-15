# 0048 — Every bake-touching change is made to work in a preview bake before hand-over
Status: superseded by [0049](../0049-code-first-one-check-round.md)
Date: 2026-11-11   Decided by: the user via the coordinator
Tags: bake, process, tests   Tickets: FEAT.222

## The user's words
Not quoted; relayed by the coordinator on 2026-11-11.

## Decision
(1) Get the feature working with `tools/preview_bake.sh --steps=... --then=<the one smoke>`; (2) run the wider tests; (3) hand
over. The full bake stays with the landing package; no own full trial bakes.

## Why
Landings that baked only at the package found bugs late; a preview gives the bake's answer in minutes.

## Consequences
Narrowed the same day to one preview per package, not per step.

## Sources
The coordinator's notes, 2026-11-11.
