# 0455 — Work runs in Opus subsessions and Codex only makes images
Status: accepted, DeepSeek clause superseded by 0533
Date: 2026-12-22   Decided by: the user   Revises in part: 0160, 0371, 0418
Tags: process, sessions, agents   Tickets: none

## Evidence
The user to Orga, 2026-12-21:

> do not use codex for reviews. only image generation

The user in the Documentation session, 2026-12-22 (00:21), on "Codex doesn't run the coordinator: only image generation":

> This is temporary, just now

The user to all main sessions, night of 2026-12-21/22:

> Do work in subsessions, do not use deepseek right now. For subsessions use opus 5.6 likely medium, unless you need high
> level refinement. Tne subsessions should be able to run quick workers, sonnet or so whenever they need. Main sessions
> stick to the topic, stick to the general plan and serve as point for checks on topic progress and discussions.

## Context
ADR 0160 sent briefed work to Sonnet workers and counted two workers and one adviser. The workflow page and two skills
offered Codex as a reviewer.

## Decision
- A main session holds its topic, the plan, the discussion with the user and the checks of results. The work runs in
  subsessions.
- A subsession runs on Opus at medium effort, higher only for hard refinement. It gets one bounded job. It may start
  quick Sonnet workers whenever it needs them.
- Codex only generates images. It does no reviews, coding, reading or coordination. This holds for now and is
  temporary; the user says when it ends.
- DeepSeek is not used for now, until the user says otherwise.

## Why
Not recorded.

## Consequences
- Revises ADR 0160: briefed work goes to an Opus subsession instead of a Sonnet worker, and the count of two workers and
  one adviser does not cap a subsession's quick Sonnet workers. The user set no number of subsessions; the few that are
  independent run at once. Its other rows stay: short jobs in the session, the coordinator's jobs never delegated, a fresh
  judge for reviews, the Fable adviser (ADR 0206). Machine limits still bound what the workers run.
- Revises ADR 0371: an available reviewer is never Codex. A fresh context of the same model stays valid.
- Revises ADR 0418: Codex stays in the worker tools but is not started as a worker.
- ADR 0412 stays whole: typed workers, their context pack and sizes.
- Third-party reviews the user approves one by one (ADR 0437) stay.

## Sources
Orga on the status board, 2026-12-21 and 2026-12-22; AGENTS.md principle 3; docs/agent-workflow.md "Fresh agents and models".
