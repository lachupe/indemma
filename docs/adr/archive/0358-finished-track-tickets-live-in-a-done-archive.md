# 0358 — Finished track tickets live in a Done archive
Status: superseded by 0509
Date: 2026-12-14   Decided by: the user
Tags: process, tickets   Tickets: FEAT.583

## The user's words
> White at it - check tickets status on the main tracks, extend the status tool. Add "Done" or "Archive" subfolder to every track, where the finished tickets land, when they are done

## Context
The status board mixed final tickets with active tickets in every track and topic.

## Decision
Each track and topic has a collapsible Done / Archive folder. The existing final-status rule in
`status_board.column` places done and superseded records there automatically. Other records stay active,
including work awaiting verification or acceptance. Reopened records return to the active list.
Progress totals include both lists. The folder starts collapsed, even when it is empty.
Ticket files and track membership stay in their existing locations; the folder is a board view.

## Why
The user asked for a separate place for finished tickets inside every track.

## Consequences
This refines the presentation from ADR 0306. The ticket record on main still owns status;
no second archive list or manual move is introduced. Existing acceptance rules still apply.

## Sources
FEAT.583; docs/manual/status-board.md; the coordinator chat, 2026-12-14.
