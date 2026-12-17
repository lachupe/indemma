---
id: "FEAT.656"
kind: "feature"
status: "open"
priority: "P1"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {}
---

# FEAT.656 — Worker types for every agent: one neutral definition, written for Claude, Codex and Antigravity; workspace links by one tool
## Goal and scope

Request: the user, 2026-12-17, about Orga's hand link ~/mume/.claude/agents -> .indemma-workflow/.claude/agents (made so sessions
started in the workspace folder get the FEAT.654 typed workers): "This needs an agent agnostic solution - for codex, antigravity
and claude".
Outcome: the worker types of ADR 0412 (fixer, reviewer, reader, map-editor) are defined once, harness-neutral, and every agent we
run (Claude Code, Codex CLI, Antigravity `agy`) gets them in its own native form; the workspace links for every harness (skills and
agent types) are made by one tool, not by hand; the workflow checkout the workspace links point to follows main without a person.
Depends on: FEAT.654 (landed cbe6625928).
Constraints: ADR 0412 (typed workers, context_pack.py), ADR 0411; no comments in code; one owner per fact; no absolute paths in
committed files.

Fact and owner: new: agent.types (the worker types and their limits), owner the neutral definition folder.

## Acceptance

- One neutral source per type (description, the tools it may use in neutral words, its compaction window, its model tier, the card
  text); .claude/agents/*.md and the Codex and Antigravity forms are generated from it, and a test fails when a generated file is
  edited by hand or is stale.
- Codex and Antigravity: find each CLI's native way to define an agent type or profile (codex 0.177: `-p/--profile` layers
  $CODEX_HOME/<name>.config.toml, project config if it has one; agy 1.5: `--agent`, `agy agents`), record the finding with the
  command output in the ticket, and use it; where a harness has no project-level form, the launcher passes the same limits as flags.
- One launcher: `tools/status_providers.py` (it already builds worker argv for codex, claude, antigravity) starts a typed worker for
  any provider: `tools/context_pack.py TYPE ID` as the prompt plus that provider's limits for the type.
- One tool makes the workspace links (~/mume/.claude/{skills,agents}, ~/mume/.agents/..., and whatever Codex/agy read) to the
  workflow checkout, replacing the hand links; it is idempotent and reports what it changed.
- The workflow checkout (~/mume/.indemma-workflow) advances to main after each landing that changes workflow files (or on the
  board service's sync), so new skills or types reach workspace sessions without a hand step.

## Validation

Fast: tests for the generator (sources -> each harness file, staleness check) and the link tool (in a temp workspace).
Deep: start one reader of each provider headless on a trivial question and show it ran as the type (tools limited, card in its
prompt); output in the ticket.

## Decisions and evidence

Hand step done by Orga 2026-12-17 (to be replaced by this ticket's tool): .indemma-workflow moved to cbe6625928, link
~/mume/.claude/agents -> ../.indemma-workflow/.claude/agents.

## Handoff / resume

Updated: 2026-12-17 CET
Commit: none yet
Next action: research each harness's native agent form, then build
Blockers / unverified: none
