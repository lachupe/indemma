# 0390 — Topic cards separate current work from report history
Status: superseded by 0509
Date: 2026-12-16   Decided by: the user (grouping), Codex (precedence)
Tags: process, sessions, tooling   Tickets: FEAT.639

## Evidence

On 2026-12-16 the user asked “Which topics are currently at work and which are not?” and approved
five activity groups, priorities on each card and historical blockers in report history.

## Decision

Use the same open questions and acceptance items as Overview for Needs your decision. Then prefer
Working now for confirmed active sessions and managed runs, Queued for actual queued assignments,
Waiting on agents for live waits, outstanding pickup requests and worker reviews, and Inactive otherwise.
Show concurrent signals on the same card. Keep P0–P3 ticket counts separate from one-time preferences.

## Why

A report can mention a package that already landed. An unfinished ticket or a named owner alone
does not establish that somebody is working. Historical reports cannot request user action.

## Consequences

This extends ADR 0368 and preserves ADR 0379. Link directly to decisions, worker controls and priority
requests. The grouping changes presentation only. The scheduler and permissions are unchanged.

## Sources

FEAT.639, docs/manual/status-board.md
