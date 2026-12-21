# 0399 — Board workers off; the user provides the sessions
Status: superseded by 0510
Date: 2026-12-16   Decided by: the user
Tags: process, sessions, tooling   Tickets: FEAT.646

## Evidence

The user, 2026-12-16: "Lets retire the board idea governing tickets for a while. TUrn the workers off, let it review
journal, landings and statistics, but i govern the sessions mzself", corrected at once: "Just turn the workers amount
to 0, i will provide the sessions. Coordinator lives off board service".

## Decision

Managed workers are off for now: `tools/status.py workers limit 0`, and no ticket is queued to them. The user provides
the working sessions. The coordinator keeps running as bounded runs launched by the board service (ADR 0368). The board
stays the place for the journal, landings and statistics, and for project messages (ADR 0366).

## Why

The board's ticket governance put routine items in front of the user; the user wants to provide the sessions directly.

## Consequences

ADRs 0388 and 0397 (managed worker allowances, up to ten workers) are suspended, not removed: `workers limit N` brings
them back on the user's word. FEAT.646 trims the user's page accordingly: ticket issues go to the coordinator, and the
user gets no Acknowledge button for items they cannot act on.

## Sources

docs/manual/status-board.md; tools/status_workers.py.
