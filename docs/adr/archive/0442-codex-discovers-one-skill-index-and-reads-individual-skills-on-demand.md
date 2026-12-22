# 0442 — Codex discovers one skill index and reads individual skills on demand
Status: superseded by 0507
Date: 2026-12-20   Decided by: the user
Tags: process, sessions, tooling   Tickets: FEAT.694

## Evidence
The user in Board and orga on 2026-12-20: "Keep one Codex skill index and load individual skills on demand".

## Context
Codex listed 41 Indemma skill names and paths at startup even with model invocation disabled.

## Decision
Expose only indemma-index under .agents/skills. It directs Codex to docs/agents/skills.md and the selected grouped body.
Keep individual Claude links and the workspace links generated from the same source.

## Why
The startup list should stay small as procedures grow.

## Consequences
Revises the Codex discovery clause of ADR 0412 and FEAT.665. Individual Codex shortcuts retire.
Claude invocations and the worker types in ADR 0418 remain available.

## Sources
FEAT.694, tools/agent_types.py, docs/agents/skills.md.
