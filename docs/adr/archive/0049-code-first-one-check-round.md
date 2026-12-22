# 0049 — Write the code and delete the old paths first, then one check round
Status: superseded by 0515
Date: 2026-11-11   Decided by: the user via the coordinator
Tags: process, bake, tests

## The user's words
> try not to lose it in repetitive bake sessions, verify runs etc. Get the code done, delete old stuff, then debug, fix tests and run verifiers.

## Decision
Write all the code and deletions of a package first; then one preview bake (only if a bake reads the change) and one
test/gate round; fix tests; hand over. No preview or gate per small step.

## Why
Per-step previews and gates cost hours and quota while the block waits.

## Consequences
Supersedes [0048](0048-preview-bake-before-hand-over.md); refined by [0070](0070-pictures-then-tests.md).

## Sources
The coordinator's notes, 2026-11-11.
