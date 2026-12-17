# 0388 — Per-account worker allowances on Arch
Status: accepted, suspended by 0399
Date: 2026-12-16   Decided by: the user (target), Codex (window and accounting)
Tags: process, sessions, tooling   Tickets: FEAT.636

## Evidence

On 2026-12-16 the user requested “how many sessions or topics to start, how many parallel workers to run, sort of, per account.”
The laptop work account stays manual.

## Decision

Arch applies editable account allowances to managed worker starts. Count each start including failures and
each distinct topic in the rolling five hours used for local budgeting. Check simultaneous workers separately.
Manual sessions share provider quota. Keep existing protection for observed external workers in the global limit.
Leave the coordinator assignment and running sessions alone when allowances change.

## Why

Each CLI profile has separate headroom and the user wants to leave room for interactive work.

## Consequences

This extends ADR 0368. Existing installations retain their settings until edited. Missing percentages stay
unknown. Explicit queue approval or coordinator selection under an active request remains necessary.

## Sources

FEAT.636, docs/manual/status-board.md
