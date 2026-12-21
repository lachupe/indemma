# 0516 — Every project message goes on the board, to one session, and wakes its reader
Status: accepted
Date: merged 2026-12-21; decisions 2026-12-12 to 2026-12-17   Decided by: the user (0366's hand-over format: Codex)
Tags: process, sessions, tooling   Tickets: FEAT.583, FEAT.608, FEAT.653, FIX.1155

## Evidence
> I decided to move to status board, so the old channel should be removed and switch to the board should be complete. (2026-12-15, 0366)
> We have to avoid broadcast messages. (2026-12-17, 0411)
> find out why sessions stop responding to board messages all the time (2026-12-13, 0353)

## Context
Files on one machine were invisible to the other (0366). One directed message in ten waited over 30 minutes (0353).
Broadcasts cost every session context on every turn, and a message to a shared name reached the wrong session (0411).

## Decision
**One transport**
- Use the board for all session messages, assignments, acknowledgements, hand-over and tool notices. Older messages are
  historical evidence only (from 0366).
- A capture waits on the actual package lock. An announcement cannot start or release a job (from 0366).

**Questions, answers, reports** (from 0340)
- They share one message log. Each response names its parent message. An answer records its author and time and closes the
  question. A question stays open until answered. Its recommended option comes first when the sender supplies options.
- An acknowledgement records reading. It answers nothing.
- The page, the inbox and the terminal board read the same conversations; the status event writer stays their owner. Open
  questions come before reports. Session notes and broadcasts form the report feed,
  newest first with topic and sender, and responses stay under their parent.

**Addressing** (from 0411; built into the board tools, so every harness follows it)
- `tools/status.py say --to=all` is refused without `--alert`. Alerts are only for a red main or a gate freeze.
- Status and landing news go into a note (`tools/status.py note --topic=TOPIC`). News about a ticket or branch goes to its
  owner session. The coordinator writes its run summaries as notes.
- A message to a session name is pinned to that session's id when sent. A name two live sessions hold is refused; the sender
  picks one id. Roles and machines stay group addresses.
- A pinned message is read only when that session acknowledges it. A reply goes to the asker's session.
- `say` and `ask` refuse a receiver that no live session, role or machine holds (from 0353).

**Waking a session** (from 0353)
- Every session keeps `tools/status.py wait` running: a Claude session as a background command, started again each time it
  ends; a session without background commands between steps, with `--minutes=5`, never sleeping longer than 5 minutes in
  one command. Runs the board starts are exempt (0405, now ADR 0510).
- The Stop hook blocks the end of a turn, once, while a message to the session is unread or no waiter runs.
- Turn-start output shows messages to the session first and folds broadcasts older than 6 hours into a count. A broadcast is
  shown to a session once and acknowledged for it (from 0411). Broadcasts never wake a session.

**Topic hand-over** (from 0366)
- A topic lead publishes one current hand-over as a structured board note: the work done, one next action, blockers, and the
  ticket and commit when applicable. Read it through the startup brief. No hand-over files.
- Evidence and original words stay on the ticket, decisions in ADRs, job state in the owning tools.
- A worker hands a branch to the coordinator separately. That message does not replace the lead's hand-over.
- A fresh session checks the note's date and branch against the live board, the assignment and the ticket before resuming.

## Why
A message that waits for the user to type in the receiving session is no channel (0353). An old hand-over could be mistaken
for an assignment or permission (0366).

## Consequences
Commands: docs/manual/status-board.md, skill indemma-channel. A yes relayed by another session is ADR 0201.

## Replaces
0340, 0353, 0366, 0411: carried whole. Dropped as history: 0366's end to the allowance in 0306 for a second transport and a
coordinator summary (done).

## Sources
ADRs 0340, 0353, 0366, 0411.
