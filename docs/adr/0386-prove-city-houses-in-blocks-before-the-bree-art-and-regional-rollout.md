# 0386 — Prove city houses in blocks before the Bree art and regional rollout
Status: accepted
Date: 2026-12-15   Decided by: the user
Tags: cities, houses, kits, process   Tickets: FEAT.633

## Evidence
The user's December 15 sequence in [FEAT.633](../tasks/backlog/features/FEAT.633.md) starts with test houses, continues with blocks in Bree, then the place study and first art batches, followed by Bree and surrounding houses.

## Context
[ADR 0384](0384-city-house-kit.md) covers reusable houses. A finished model can conceal a mismatch between the playable layout and its exterior. The first detailed pieces depend on proving both.

## Decision
Test the construction on several simple houses together and then on a small Bree selection using blocks. Study Bree before committing to the production artwork. Prove the first finished buildings before extending to the town and then to nearby houses. Plan now for scaling, condition, decoration, roof variation and later cultural reuse.

## Why
The user wants to see how the pieces fit and judge each step. A change to a joint or doorway is cheaper while it is a block.

## Consequences
The [implementation sequence](../plan/city-house-implementation.md) gives proposed engineering checks. It preserves ADR 0215 for eligible building models and ADR 0382 for the playable Pony. Specific art choices, module counts, zoom tuning and additional cultures remain open. No future asset purchase or release follows from this decision.
