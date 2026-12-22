# 0080 — One gate, one bake: test the code before the bake, bake once, land that bake
Status: superseded by 0515
Date: 2026-11-20/21   Decided by: the user
Tags: process, bake, landing, tests

## The user's words
> ONE gate, ONE bake, tests (some).

## Context
On 2026-11-21 eight bakes were spent on three tickets on the look-first path.

## Decision
- When no one else works on the test machine, one owner takes one ticket from worktree to landing, and the world bakes once.
- The quick gate runs on the code before the bake; then the one bake (a package, `tools/land_package.sh`); on that bake run
  only the tests that read the baked world.
- A failed test is fixed on the branch and the package resumed; a test, ticket or docs fix needs no rebake, a data fix
  restarts at its earliest stale stage.
- Pictures after landing; a look before landing only when the user wants to see a change first.

## Why
Repeated preview and package bakes cost hours.

## Consequences
Supersedes [0073](0073-one-topic-baked-once.md). Procedure: AGENTS.md "Integrate" (solo warrior mode) and docs/manual/landing.md.

## Sources
The coordinator's notes, 2026-11-21; AGENTS.md "Integrate".
