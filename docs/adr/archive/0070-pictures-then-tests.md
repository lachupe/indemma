# 0070 — Iterate a bake change on pictures; run the tests once the look is right
Status: superseded by 0515
Date: 2026-11-16   Decided by: the user
Tags: process, bake, tests, pictures

## The user's words
> Run bake, take pictures until you reach the desired result, then only run tests.

## Decision
While iterating on a look: `tools/preview_bake.sh` on only the needed steps with `--then=capture`, never `--verify` and no
gate. Fix and repeat until the pictures are right. Then run the checks once (`--verify` or the gate) and hand over.

## Why
The map-tier verify took over an hour per preview, and gates run per iteration were wasted on looks that then changed.

## Consequences
Refines [0049](0049-code-first-one-check-round.md). AGENTS.md "Verify".

## Sources
The coordinator's notes, 2026-11-16; AGENTS.md "Verify".
