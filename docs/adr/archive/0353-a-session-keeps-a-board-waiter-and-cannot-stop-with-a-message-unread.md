# 0353 — A session keeps a board waiter and cannot stop with a message unread
Status: superseded by 0516
Date: 2026-12-13   Decided by: the user
Tags: process, sessions   Tickets: FEAT.608

## The user's words
> find out why sessions stop responding to board messages all the time

> Ok, write a document for the feature first, then implement this. Let me know what i need to do to let running sessions know about this later

> Neon also seems to get stuck i na timer and ignores my messages

## Context
Over two days the board carried 567 directed messages: half were read within a minute, one in ten waited over 30
minutes, the worst 8.6 hours, and 141 were never read. The hooks show the board only when a session takes a turn; a
session at its prompt takes none, the Stop hook's output never reached the model, sessions without hooks (Neon/agy,
Codex) never looked, 31 messages went to names no session held, and a day of broadcasts buried each new message.
FEAT.608 has the measures.

## Decision
- Every session keeps `tools/status.py wait` running: a Claude session as a background command, started again each
  time it ends; a session without background commands between steps, with `--minutes=5`, never sleeping longer than
  5 minutes in one command.
- The Stop hook blocks the end of a turn, once, while a message to the session is unread or no waiter runs.
- `say` and `ask` refuse a receiver that no live session, role or machine holds.
- Turn-start output shows messages to the session first and folds broadcasts older than 6 hours into a count.

## Why
A board message that waits for the user to type in the receiving session is no channel; the user had to relay.

## Consequences
Refines ADR 0340 (questions, reports and replies share the message log) and the hooks of FEAT.583: delivery no longer
depends on the receiver's next turn. Waking costs a short turn per message; broadcasts never wake a session.

## Sources
FEAT.608; docs/manual/status-board.md "Waking a session".
