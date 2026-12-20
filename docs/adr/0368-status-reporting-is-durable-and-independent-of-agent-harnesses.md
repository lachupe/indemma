# 0368 — Durable status and short-lived coordinator runs
Status: accepted, revised in part by 0389, 0444
Date: 2026-12-15   Decided by: the user (target), Codex (implementation)
Tags: process, sessions, tooling   Tickets: FEAT.620

## The user's words

> Ok, review the status board, clean up the design, messages and make sure I get all the important information in readable and clean form.
> I am mostly interested in sessions, topics state, decisions required, issues and report on where sessions stand on the topics.
> Then refactor the status tool, make sure it runs on arch always and session setup knows how to work with it.
> Align with the Streamline project organisation session, it is refactoring our orga docs

The user also asked who reacts to landing requests after the coordinator chat closes and who knows about important
bakes and a full queue. The target is a durable coordinator role and queue whose agent work runs when needed,
with reports on the board. The organisation session relayed the clarification on the same date:

> Wait, i thought coordinator wanted 5o get rid of permanent coordinatoe session and have shirt lived instances launched by the service.

## Decision

The board service refreshes shared state and serves the page independently of an agent chat. The designated
integrator runs it under the user service manager with restart and logout/boot persistence. A health endpoint reports
process identity, synchronization and coordinator dispatch separately. Offline sync preserves stored observations.

The explicitly assigned coordinator service dispatches bounded runs through a harness adapter. Only one run holds
its lock. The durable run journal records triggers, outcome and next check; interrupted or failed runs require a new
trigger or explicit retry. Running landing jobs and queued packages cause follow-up checks. Agents use the existing
landing and package tools and leave long jobs detached. The initial adapter invokes the installed Codex CLI with the
user's configured model and full-access policy; another provider can use the command adapter's stdin contract.

Enabling the dispatcher transfers the coordinator assignment to the service. Pause it before assigning a human chat
and wait for a running bounded invocation to finish. Neither registration, provider metadata, host presence nor service
health grants coordinator authority. This implements ADR 0200 with a durable role and replaceable invocations.

Session identity and progress have a neutral event contract. Harness adapters discover metadata; an open tab does
not prove work is running. Reports age into unknown unless a recorded job confirms activity. Topic updates and
explicit handovers remain distinct; startup shows both when the update is newer. Preserve legacy events.

An acknowledgement means read. An explicit actionable request stays pending until handled or superseded. Do not
infer completion from message text. Show sessions, topic progress, decisions and issues first; detailed tickets,
finished tickets, old conversations and tool reports remain available behind secondary views or disclosure controls.

## Topic focus, 2026-12-15

For FEAT.620 the user requested “full area available, not real full screen” for one topic, including
tickets, dependencies, a Gantt view, priorities and time planned and spent. Each topic opens in the
board area with its own address. The goals list defines membership. Ticket records supply explicit
dependencies, plans and effort. Calendar spans and measured gate runtimes remain distinct from effort.
Missing hours stay unknown. The existing priority requests and session reports remain authoritative.

The user also requested “I need to see and quickly intervene if needed.” A one-time topic priority
or next-ticket request goes through the coordinator using the board’s tracked messages. One ticket can
be next. A preference neither authorises new workers nor cancels jobs. The overview shows the response
and lets the user withdraw an open preference.

## Progress and design checks, 2026-12-15

For FEAT.620 the user asked the coordinator to check whether work remains sound and faithful to the
original design with a secondary advisor while collecting progress. The service watches answered board
questions, explicit continuation handovers and unfinished working reports. Active workers and independent
reviewers submit separate evidence through existing request states. A reported discrepancy holds the
affected branch at handover. The coordinator handles missing pickup, missing reviews and disagreements.
Timing defaults and registration are in the status manual. The watcher grants no authority to launch workers.

## Managed assignments (2026-12-15)

The user asked to “actually start fresh workers when needed, give them the topic handover and manage
parallel work and token limits automatically.” The Arch service owns admission and starts one isolated
CLI per assignment. Only explicit assignments or coordinator selections tied to active requests qualify.
Missing capacity holds work, with one Codex slot allowed on fresh weekly-only telemetry. Under ADR 0389 the optional local token
budget reserves capacity before launch. Final counts depend on provider reporting. The service retains
interrupted work for inspection. Workers receive no landing authority.

## Owner check

`status_store.append` owns events and `put_machine` owns snapshots. `status_runtime.sessions` folds session
observations. `status_board.topic_updates` owns current progress, while `topic_handoffs` retains the explicit handover
contract from ADR 0366. `status_messages.Messages` folds request resolution. `status_service.health` reports the
service; `status_dispatch.tick` alone launches coordinator invocations under a local integrator lock. Page and CLI
read these owners. Harness adapters read metadata only. No gameplay, bake stage or mirrored decision was added.
The contract tests cover state ageing, real command dispatch, exclusivity, failure stops and service process identity.

## Follow-up cadence

ADR 0444 revises when the service launches a model for unchanged work.
