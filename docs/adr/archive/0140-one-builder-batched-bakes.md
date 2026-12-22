# 0140 — One builder: sessions only code and hand over; the coordinator merges and bakes, in batches
Status: superseded by 0515
Date: 2026-11-26   Decided by: the user via the coordinator
Tags: process, bake, landing

## The user's words
> optimize the use of baking, merge commits and work, use batches, work in solo warrior kind

(The user, 2026-11-26, as passed on by the coordinator.) The method itself is recorded without a quote: "Method: sessions CODE ONLY and hand over branch+SHA; the coordinator merges and runs every bake; one topic at a time" (the coordinator's notes, 2026-11-25).

## Context
Several sessions each ran their own previews and bakes, and the test machine was oversubscribed. Landing already had the
solo-warrior mode and batching (AGENTS.md; [0051](../0051-batch-bakes-into-one-package.md), [0080](0080-one-gate-one-bake.md)),
but sessions still baked on their own.

## Decision
- Sessions only write code and tests and hand over a branch and its SHA, stopped at `tools/quick_gate.sh`.
- The coordinator merges the branches and runs every bake, one package per batch, one bake per package, in solo-warrior
  style (`tools/land_package.sh`).
- One topic at a time. Several small items batch into one package; no string of small baked packages.

## Why
The user's words above: fewer bakes, fewer merges, more done per bake.

## Consequences
Confirms and extends [0051](../0051-batch-bakes-into-one-package.md) and [0080](0080-one-gate-one-bake.md) to who may bake.
Workers do not bake or preview-bake (they already may not, since 2026-11-17).

## Sources
The coordinator's notes, 2026-11-25 and 2026-11-26; the solo-warrior and land-in-batches paragraphs of AGENTS.md.
