# 0051 — Bake-touching changes are batched into one package with one bake
Status: accepted
Date: 2026-11-12; first 2026-10-22, restated 2026-11-04, 2026-11-08, 2026-11-14   Decided by: the user
Tags: bake, landing, process

## The user's words
> I would prefer moving slower, but getting things done.

> why are we slowly migrating part by part and slowly measure all the crap? Can we speed this up?

> Why not just do more steps at once?

> collect a few changes and land them at once; use arch time efficiently

## Context
On 2026-10-22 the user asked why the bake ran so often; on 2026-11-08 each slice paid a gate, a release bake (about 25
minutes), a census and captures for 1-2% of the sides; on 2026-11-12 four single bake landings were chained in a row.

## Decision
Ready bake-touching branches are collected and landed as one package with one bake (`tools/land_package.sh`, the landing
queue). Short worker jobs are chained on one branch and land once, with one census or ratchet move per landing and
pictures only of what the user will look at. Trivial fixes wait for the batch. Client-only, test-only and docs branches
land alone without a bake. A red package drops the culprit and goes again with the rest.

## Why
The per-landing overhead, not the work, set the pace; one combined bake beat several.

## Consequences
Supersedes [0028](0028-release-bakes-only-for-big-changes.md). Docs: [0057](0057-docs-land-without-tests.md). AGENTS.md "Integrate".

## Sources
The coordinator's notes, 2026-10-22, 2026-11-04, 2026-11-08, 2026-11-12, 2026-11-14.
