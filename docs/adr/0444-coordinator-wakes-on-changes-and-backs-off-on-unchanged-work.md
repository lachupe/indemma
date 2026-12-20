# 0444 — Coordinator wakes on changes and backs off on unchanged work
Status: accepted, revised in part by 0446
Date: 2026-12-20   Decided by: the user (goal), Codex (implementation)
Tags: process, sessions, tooling   Tickets: PERF.160

## Context

The user requested lower coordinator token use through cheaper models, fewer runs and shorter input and output.
On 20 December, 45 invocations from 05:00 to 09:00 used 1,262,622 tokens excluding cache reads. An open request
kept the old five-minute timer active even when nobody had sent new work.

## Decision

The service continues checking the board every 30 seconds. Wake a coordinator for new messages and queue entries,
job endings, landing outcomes, explicit retries and the two local bake cutoffs. Persist the observed signals across
service restarts. Wait an hour between checks of unchanged pending work. Acknowledgement alone is never completion.
Keep failed runs held until an explicit retry or new work. The existing assignment and exclusive dispatch lock stand.

Claude coordinator accounts use Haiku on routine hourly checks and Sonnet on changes. Use low effort for Claude
and Codex coordination. Keep the configured account order and worker models. Give the coordinator a compact change
summary and use brief status commands for routine checks. Full evidence remains available for decisions.

## Consequences

This revises the follow-up cadence under ADR 0368. No change to landing authority, gates, ownership or ADR 0421.
Stalled work without new evidence can wait up to an hour. Provider availability and an active invocation can delay dispatch.
