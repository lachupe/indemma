# 0512 — The coordinator is a durable role run by the board service in short runs, woken only by direct work
Status: accepted
Date: merged 2026-12-21; decisions 2026-12-15 to 2026-12-20   Decided by: the user (goals), Codex and Claude (implementation)
Tags: process, sessions, tooling, landing   Tickets: FEAT.620, FEAT.645, PERF.160, PERF.161

## Evidence
> Wait, i thought coordinator wanted 5o get rid of permanent coordinatoe session and have shirt lived instances launched by the service. (2026-12-15, 0368)
> Wake for user and session messages. Save automated reminders for the next run. (2026-12-20, 0446)
> we cannot wait 150 minutes until some bake finishes, this can and must be deployed within minutes (2026-12-16, 0398)

## Context
Landing requests waited on a chat being open. A timer then spent 1.26 million tokens in four hours on unchanged work (0444).
A board restart could have killed a running bake (0398).

## Decision
**Service and role** (from 0368)
- The board service refreshes state and serves the page independently of any agent chat, on the designated integrator under
  the user service manager with restart and boot persistence. Health reports process identity, synchronization and dispatch separately. Offline sync keeps
  stored observations; legacy events are preserved.
- The explicitly assigned service dispatches bounded coordinator runs through a harness adapter. Only one run holds the lock.
  A journal records trigger, outcome and next check. An interrupted or failed run needs a new trigger or an explicit retry.
- Runs use the existing landing and package tools and leave long jobs detached. The first adapter calls the installed Codex CLI
  with the user's configured model and full-access policy. Another provider uses the command adapter's stdin contract.
  For now Codex does no coordination (0455; the user, 2026-12-22: "This is temporary, just now"), so this adapter stays off.
- Enabling the dispatcher transfers the assignment to the service. Pause it, and wait for a running invocation to finish,
  before assigning a human chat. Registration, provider metadata, host presence and service health grant no authority.

**When it wakes** (from 0446)
- For user and session messages addressed to the role or its sessions, its own job endings and landing outcomes, explicit
  retries, and the 13:00 and 22:00 local bake cut-offs.
- Not for queue changes, unrelated jobs or a timer: there is no routine hourly run. Automated reminders wait in the inbox for
  the next run. Send a direct message for urgent work. A missing machine observation does not prove a job ended.
- The service polls every 30 seconds without a model call and keeps the observed signals across restarts (from 0444).
- Low effort, the standard model tier, compact change summary, brief status commands, the configured account order. Full evidence stays available for
  decisions. An acknowledgement alone is never completion. Failed runs stay held until a retry or new work (from 0444).

**What the board shows and asks** (from 0368)
- Sessions, topic progress, decisions and issues first. Detailed tickets, finished tickets, old conversations and tool reports
  sit behind secondary views.
- An open tab does not prove work is running. Reports age to unknown unless a recorded job confirms activity. Topic updates
  and hand-overs stay distinct; startup shows both when the update is newer.
- An acknowledgement means read. An actionable request stays pending until handled or superseded. Completion is never inferred
  from message text.
- Each topic opens in the board area at its own address, with its tickets, dependencies, Gantt view, priorities and time planned
  and spent. The goals list defines membership; ticket records supply dependencies,
  plans and effort. Calendar spans and gate runtimes are not effort. Missing hours stay unknown.
- A one-time topic priority or next-ticket request goes through the coordinator as a tracked message. One ticket can be next.
  A preference authorizes no worker and cancels no job; the overview shows the response and the
  user can withdraw it. Existing priority requests and session reports stay authoritative.
- While collecting progress the coordinator checks, with a secondary adviser, that work stays sound and faithful to the original
  design. It handles missing pickup, missing reviews and disagreements.
- The service watches answered questions, continuation hand-overs and unfinished working reports. Workers and independent
  reviewers submit separate evidence. A reported discrepancy holds the branch at hand-over. The watcher starts no worker.

**Owners** (from 0368; the page and the CLI only read them)
- `status_store.append` events; `put_machine` machine snapshots; `status_runtime.sessions` session observations;
  `status_board.topic_updates` current progress; `topic_handoffs` the explicit hand-over; `status_messages.Messages` request
  resolution; `status_service.health` the service. `status_dispatch.tick` alone launches coordinator runs.

**Deploying the board** (from 0398)
- A detached job leaves its starter's cgroup (`tools/lib/detach.sh`), so restarting the service never stops a bake. Without a
  lingering user manager, jobs keep the plain session detach.
- The service and the coordinator run from the coordinator's checkout, a locked worktree pinned to main where no session or
  landing works; `tools/status.py service install --root=CHECKOUT` and `coordinator enable --root=CHECKOUT` name the same folder.
  Deploy by moving it to main and `tools/status.py service restart`. No bake or landing has to end first.
- The board and operations tools stay on main for now; moving them (FEAT.645) waits.

## Why
The role must outlive a chat, and a run with no new work buys nothing. Tying a page deploy to the slowest job makes both worse.

## Consequences
Stalled work without new evidence can wait until the next bake cut-off. Landing authority, gates and the bake windows
(ADR 0515) are unchanged. One coordinator leads, on either machine: ADR 0200.

## Replaces
- 0368: carried, except managed assignments (in ADR 0510) and the follow-up cadence (replaced by 0444, then 0446).
- 0398: items 1-3. Item 4 is in ADR 0509, item 5 in ADR 0519.
- 0444: carried, except waking on queue entries, the hourly check and the model tier for it: replaced by 0446.
- 0446: carried whole.

## Sources
ADRs 0368, 0398, 0444, 0446, read with 0455.
