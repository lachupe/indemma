# 0282 — A quick-fix release may skip the map tier
Status: superseded by 0475
Date: 2026-12-06   Decided by: the user (via the coordinator)
Tags: release, tooling   Tickets: none

## The user's words
> How long will the test take? / Do we have tools to release without the test?

> Like a quick fix build.

> Ok. Build tools for quick fixes release. Do a release without the test. Then run the test with 4 workers or 5 if possible

## Context
v0.1.0 was ready on main with a handful of player-facing fixes, but its map-tier run takes about two hours, and
promote.py (ADR 0217) refused every commit without a recorded map-tier result.

## Decision
`tools/release/promote.py SHA vX.Y.Z --untested` promotes a main commit without a map-tier result. Every other rule of
ADR 0217 holds (main only, forward only, a new well-formed tag, the integrator alone pushes). The tag's message says
the map tier was not run at that commit. The map tier is run on the commit afterwards; what it finds is fixed forward
in the next update. `tools/release/update.sh` builds, merges, signs and makes an update's delta in one command, ending
in the upload's dry run; the upload still waits for the user's go.

## Why
Small fixes reach players the same day instead of after a two-hour test run.

## Consequences
Refines ADR 0217: a recorded map-tier result is the default, no longer the only way. The release owner names the
quick-fix release as such to the user.

## Sources
tools/release/promote.py, tools/release/update.sh, docs/manual/releasing.md; the coordinator's notes, 2026-12-06.
