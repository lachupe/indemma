# 0025 — The full verifier runs at night or when the user asks
Status: superseded by 0513
Date: 2026-10-24; restated 2026-11-11   Decided by: the user
Tags: tests, verifier, process

## The user's words
> Why are you running verifier run midday?

## Context
On 2026-10-24 the user set the verifier to nightly plus by hand, not a running loop. On 2026-11-11 a midday run started
because an old handover said "rerun once FEAT.210 lands"; it held Godot slots about 35 minutes and blocked previews.

## Decision
The full suite is the verifier's: run it overnight or when the user asks, never midday on an agent's own reading. A
handover note is not the user's ask. Daytime landings get the quick gate and uncached python tests.

## Why
The verifier holds the test machine and blocks everyone else's work.

## Sources
The coordinator's notes, 2026-10-24 and 2026-11-11; AGENTS.md "Verify".
