# 0446 — Coordinator runs on direct messages and its own calls
Status: superseded by 0512
Date: 2026-12-20   Decided by: the user
Tags: process, sessions, tooling   Tickets: PERF.161

## Context

Six of 17 recent coordinator runs had only automated reminders. The user chose
“Wake for user and session messages. Save automated reminders for the next run.”

## Decision

Revise ADR 0444. Keep board polling independent of model calls. Dispatch for direct user and session
messages to the role or its sessions, coordinator job endings and landing outcomes, explicit retries
and the 13:00 and 22:00 local bake calls. Ignore queue changes, unrelated jobs and the old hourly timer.
Retain pending tool reminders in the inbox and check them at the next invocation. Keep low effort,
provider order, compact reports and exclusive dispatch. There is no routine hourly model call.

## Consequences

Automated follow-ups may wait until the next bake call. Send a direct message for urgent work.
Missing machine observations alone cannot prove a job ended.
