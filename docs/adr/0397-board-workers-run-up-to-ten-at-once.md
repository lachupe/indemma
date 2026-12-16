# 0397 — Board workers run up to ten at once
Status: accepted, suspended by 0399
Date: 2026-12-16   Decided by: the user
Tags: process, sessions, tooling   Tickets: FEAT.620

## Evidence
The user, 2026-12-16, on the status board's Workers settings: "I want to be able to set higher limits. Like 6 workers
in parallel total, actually up to 10".

## Context
The board refused any parallel limit above 2, globally and per account. The cap came from ADR 0160's "at most two
workers and one adviser at once", written when sessions launched their own workers.

## Decision
- The user sets the board's parallel worker limit from 0 to 10 on Workers (`tools/status.py workers limit 0..10`).
- Each account's "Max at once" also goes up to 10; the global limit still applies.
- The limit is the user's setting; sessions do not raise it themselves.

## Why
The user wants more board workers running at once.

## Consequences
Revises in part ADR 0160: its "at most two workers" stands for workers a session starts itself, not for workers the
board starts under the user's limit. Machine limits (Godot slots, memory, `machine.conf`) still govern what the
workers run.

## Sources
FEAT.620, `tools/status_providers.py` MAX_PARALLEL, docs/manual/status-board.md.
