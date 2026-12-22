# 0391 — Track readiness follows independent ticket dependencies
Status: superseded by 0509
Date: 2026-12-16   Decided by: the user
Tags: process, sessions, tooling   Tickets: FEAT.640

## Evidence

On 2026-12-16 the user clarified “If the track only has one chain of tickets and next ticket is blocked - the track is blocked”.

## Decision

Evaluate all remaining tickets against the same dependency and hold checks used for worker pickup.
Show independent candidates in priority order. Report a track blocked only if every remaining path
is held and no current work is confirmed. A delayed priority request, a queued ticket and provider
capacity describe pickup separately. Preserve specific ticket requests and existing work.

## Why

Delaying one ticket can leave other independent work eligible. Free compute slots alone cannot
establish whether a ticket or a whole track can advance.

## Consequences

This extends ADR 0390. Explicitly numbered child lists supply membership for a parent whose ticket cell
says “the list below”. Check claims and scope before scheduling. No new automatic assignment authority.

## Sources

FEAT.640, docs/plan/goals.md, docs/manual/status-board.md
