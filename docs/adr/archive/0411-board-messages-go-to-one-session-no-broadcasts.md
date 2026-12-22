# 0411 — Board messages go to one session; no broadcasts
Status: superseded by 0516
Date: 2026-12-17   Decided by: the user
Tags: process, sessions, tooling   Tickets: FEAT.653

## Evidence
The user, 2026-12-17: "We have to avoid broadcast messages." and "Please, look into fixing the messaging system. And
not just for claude, but for other possible agents as well."

## Context
Since 12-16 the board's hook printed every unacknowledged `-> all` message on each prompt and stop of every session
(30 messages, about 23 KB, on 2026-12-17); most concerned one owner. Claude Code derives a session name from its
folder plus two hex characters, so two live sessions were both `mume-bf`; a message to that name reached both, and an
ack by either marked it read for the other.

## Decision
- `tools/status.py say --to=all` is refused unless `--alert` is given. Alerts are only for a red main or a gate
  freeze. Status and landing news go into a note (`tools/status.py note --topic=TOPIC`), news about a ticket or branch
  to its owner session.
- A message to a session name is pinned to that session's id when it is sent. A name that two live sessions hold is
  refused; the sender picks one id. Roles and machines stay group addresses.
- A message pinned to a session is read only when that session acknowledges it. A reply goes to the asker's session.
- The hook shows a broadcast to a session once and acknowledges it for that session.
- These rules sit in the board tools, so Claude, Codex and any other harness that uses `tools/status.py` follow them.

## Why
Every broadcast costs every session context on each turn; a misrouted message wakes the wrong session and can hide
from the right one.

## Consequences
The coordinator writes its run summaries as notes. Refines the board message rules of FEAT.583 and FEAT.608.

## Sources
FEAT.653; `tools/status.py`, `tools/status_messages.py`, `tools/status_page.py`; docs/manual/status-board.md.
