# 0028 — Release bakes only for big changes, the nightly verifier, or on request
Status: superseded by [0051](../0051-batch-bakes-into-one-package.md)
Date: 2026-10-29   Decided by: the user
Tags: bake, landing, store

## The user's words
> I'd do releases when something really big happened, when verifies runs and when I ask to

## Context
25 releases in 7 days grew the store repo to 7.3 GB and caused landing clashes.

## Decision
A release bake (writes data/world, pushes the store) runs only when something big landed, when the verifier runs, or
when the user asks. Land-changing work in between lands with a trial bake outside data/world plus the map tier.

## Why
Store growth and landing clashes.

## Consequences
Later every package landing bakes once for its whole batch, which replaced this cadence.

## Sources
The coordinator's notes, 2026-10-29.
