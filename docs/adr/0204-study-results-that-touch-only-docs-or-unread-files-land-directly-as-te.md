# 0204 — Study results that touch only docs or unread files land directly as text
Status: accepted
Date: 2026-12-01   Decided by: the user via the coordinator
Tags: process, studies

## The user's words
> i would just land them, if only docs are involved or other files not disturbing baking or code

## Context
Study results were wrapped in packages although they change nothing the bake or the game reads.

## Decision
A study result whose files are only docs or files that neither the bake nor code reads lands directly as a text-only landing (`tools/land.sh --no-tests`, ADR 0057), without a package. A result that touches a file the bake or code reads goes through the normal gate and batch. The question of the Batch API versus an adviser for the review stays as skill mume3d-research says.

## Why
The user's words above.

## Consequences
Skill mume3d-research step 6 says so. Extends ADR 0057.

## Sources
The user, 2026-12-01, answering the pre-public audit's open questions (given to the arch coordinator); the audit hand-over, section 4.
