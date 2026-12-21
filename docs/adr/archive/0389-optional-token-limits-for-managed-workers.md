# 0389 — Optional token limits for managed workers
Status: superseded by 0510
Date: 2026-12-16   Decided by: the user
Tags: process, sessions, tooling   Tickets: FEAT.638

## Evidence

On 2026-12-16 the user asked to “set default to no limit” for the five-hour token budget.

## Decision

Default to no local five-hour token ceiling and no derived per-run token cutoff. Continue to count
reported tokens. Explicit finite budgets keep the existing reservation and cutoff behavior.

## Why

The user manages capacity by account, worker starts and concurrency.

## Consequences

This revises the local reservation rule in ADR 0368. Existing saved limits can be changed on Workers.
Keep account allowances, provider quotas, timeouts and assignment checks.

## Sources

FEAT.638, docs/manual/status-board.md
