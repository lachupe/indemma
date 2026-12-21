# 0509 — The board page: the user's clicks are events, and each list means one thing
Status: accepted
Date: merged 2026-12-21; decisions 2026-12-12 to 2026-12-16   Decided by: the user (0345's design points: the session building it; 0390's precedence: Codex)
Tags: process, tickets, acceptance, sessions, tooling   Tickets: FEAT.583, FEAT.639, FEAT.640, FEAT.646, FIX.1178

## Evidence
> integration of acceptance tool and communication board visible on the tool. So i could read and may ne send messages as well (2026-12-12, 0345)
> If the track only has one chain of tickets and next ticket is blocked - the track is blocked (2026-12-16, 0391)
> If there is an open branch, which was not finished and not handed over, it is not waiting (2026-12-16, 0392)

## Context
The user answered on a second tool, and the page mixed finished tickets, old reports and unfinished branches with what needs
attention.

## Decision
**What the user can do** (from 0345)
- Acceptance shows, per ticket at stage `user`, title, pictures (enlarge, arrow keys), the last hand-over note, Accept and Not
  yet (which needs a note). Each question or decision shows its text, the recommended option, an input, You decide, Submit
  and Do not understand, let's talk.
- Every click is an event (`answered`, `delegated`, `talk`, `verdict`) addressed to the ticket's owner, the coordinator when it
  has none. `talk` also messages the owner and the coordinator; `delegated` also tells the coordinator.
  `tools/status.py answers` lists the unread ones; they also show in the inbox and at each prompt.
- Accept and Not yet write a results file (Done, or Broken with the note). A record changes only when the coordinator runs
  `tools/accept.py apply`. The page never edits a record
  and no click sets a stage.
- Messages lists every message, note and response, newest first with the user's unread marked. It sends, answers, replies and
  marks read with the user as author, through the functions the CLI uses. Nothing in a message is run. Each session card has a one-line message box.
- A P0-P3 click on any ticket row writes a `priority` event to the ticket's owner, the coordinator when it has none. The record stays the only source: the mark is pending until
  `tools/status.py priorities --apply` has written it. Clicking the record's own priority takes the request back.
- A refresh swaps only sections whose text changed and keeps what is open, the tab, scroll, focus and typed text. It waits
  while text is selected, a field has focus or holds text, or a picture is enlarged. What was opened survives a reload.

**Safety** (from 0345)
- The page listens on 127.0.0.1 by default. A post needs the page's token, this server's Host and Origin (when sent), no
  cross-site fetch mark and a JSON body. Pictures are served by ticket and number, never by a path from the request.

**What each list means**
- Issues shows only what the coordinator raises. Reconciliation findings go to the coordinator. No Acknowledge button on items
  the user cannot act on (from 0398).
- Topic groups, first match wins, other signals stay on the card (from 0390): Needs your decision (the same open questions and
  acceptance items as Overview); Working now (confirmed active sessions and managed runs); Queued (queued assignments);
  Waiting on agents (live waits, outstanding pickup requests, worker reviews); Inactive. Historical blockers stay in report
  history. Cards link to decisions, worker controls and priority requests. P0-P3 counts are separate from one-time preferences. Grouping changes presentation only.
- A track is blocked only when every remaining path is held and no current work is confirmed. All remaining tickets are
  checked with the dependency and hold checks used for pickup, independent candidates in priority order. A delayed priority
  request, a queued ticket and provider capacity describe pickup separately. Numbered child lists supply membership for a
  parent whose ticket cell says "the list below". Specific ticket requests and existing work are kept. Check claims and
  scope before scheduling; this grants no assignment authority (from 0391).
- Waiting lists only finished work submitted for landing: a tracked coordinator request with PLEASE LAND or LAND PLEASE, the
  pushed branch and the matching revision, visible until package pickup. Holds, superseded requests and completed work are
  excluded. Machine waits show in Job queue, unfinished branches in Branch activity (from 0392).
- Done / Archive in each track and topic holds done and superseded records automatically and starts collapsed, even when
  empty. Work awaiting verification or acceptance stays active, reopened records return, and totals include both lists. It is
  a view: no file moves and no second list is kept (from 0358).

## Why
One place for the user's looks and answers. Branch age, local edits, gates and job queues do not establish readiness to land
(0392). An unfinished ticket or a named owner does not show that somebody is working (0390).

## Consequences
What leads the page is ADR 0512 (0368). Commands: docs/manual/status-board.md.

## Replaces
- 0345: carried, except its tab list and default tab (replaced by the order in 0368) and record changes "on a branch the
  coordinator lands" (replaced by 0400: published on the records branch at once).
- 0358, 0390, 0391, 0392: carried whole.
- 0398: item 4 only. The rest is in ADR 0512 and ADR 0519.

## Sources
ADRs 0345, 0358, 0390, 0391, 0392, 0398.
