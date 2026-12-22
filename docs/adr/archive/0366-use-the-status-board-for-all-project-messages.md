# 0366 — Use the status board for all project messages
Status: superseded by 0516
Date: 2026-12-15   Decided by: the user (transport), Codex (handover format)
Tags: process, sessions, tooling   Tickets: FIX.1155

## The user's words

> I decided to move to status board, so the old channel should be removed and switch to the board should be complete.

> Is the entry point for the new sessions clean, clear and obvious - where to start, where to get briefed?
> Shall we standardize the handover process for the topics?
> Currently handover files are all over the place.

## Decision

Complete the transition in ADR 0306. Its temporary allowance for a second transport and coordinator
summary ends here. Use the same board for all session messages, assignments, acknowledgements,
handover and tool notices. Preserve the old messages as historical evidence only. A capture waits on
the actual package lock (ADR 0323). An announcement cannot start or release a job.

A topic lead publishes one current handover as a structured board note. It names the work done, one
next action and blockers, with the ticket and commit when applicable. Read it through the startup brief.
Keep evidence and the original words on the ticket, decisions in ADRs and job state in the owning tools.
A worker hands a branch to the coordinator separately. Its message cannot replace the topic lead's handover.

## Why

Files on one machine were invisible to the other machine's inbox. A missing end line could stall
verification for hours. An old handover could be mistaken for an assignment or permission.

## Consequences

The [board manual](../../manual/status-board.md) defines the commands. A fresh session checks the note's
date and branch against the live board, the current assignment and the ticket before resuming.
History remains available for evidence. No new handover files are needed.
