# 0160 — Fresh agents and models by job: own session for short context-bound jobs, Sonnet workers for briefed work, Opus or Fable for an outside view
Status: accepted, revised in part by 0371, 0397, 0455
Date: 2026-11-28   Decided by: the user
Tags: process, agents, skills   Tickets: FEAT.392

## The user's words
> Ok, do we have clean policy, when 5o start a fresh agent for a skill and when not? Which models are preferred where?

> Sounds good

(the second answering the proposed table, which is the Decision below)

## Context
The rules were spread over AGENTS.md principles 3 and 4, docs/agent-workflow.md and one provider's private memory (Sonnet for
known-cause fixes, Opus advisers, 1-2 workers, a fresh worker after a limit stop), which Codex and other machines never read; no
skill said whether to run in the session or in a fresh agent, nor on which model.

## Decision
The table and rules in [agent workflow, "Fresh agents and models"](../agent-workflow.md#fresh-agents-and-models), and each skill's
`Runs:` line: short jobs that need the session's context run in the session; the coordinator's landing jobs are never delegated;
briefed, checkable work goes to a fresh Sonnet worker in its own worktree; unknown-cause diagnosis and cross-system or bake code to
Opus; an independent judgement (verifier, adviser, review) to a fresh Opus at high effort, Fable for a call that would stop a ticket
or before a paid special-place model. Every launch names its model; at most two workers and one adviser at once; a worker that hits
a limit or outgrows its brief is replaced by a fresh one with a state note, never resumed.

## Why
Cost against quality, from days that went wrong: workers on the default top model for simple work burned the budget (2026-10-21:
"use sonnet agents for simple fixes"); ten parallel workers made the coordinator a merge router (2026-10-17); resumed workers re-read
whole transcripts.

## Consequences
Refines AGENTS.md principles 3 and 4 (which stay) and moves the private-memory rules into the repository. Claude Code skill front
matter can also carry `model` or `context: fork`; not used until tried, since Codex reads only the text `Runs:` line.
