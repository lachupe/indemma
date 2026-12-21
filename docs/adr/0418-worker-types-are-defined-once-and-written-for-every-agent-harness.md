# 0418 — Worker types are defined once and written for every agent harness
Status: accepted, revised in part by 0455
Date: 2026-12-17   Decided by: the user (via the coordinator)
Tags: process, sessions, tooling   Tickets: FEAT.656

## Evidence
The user, 2026-12-17, about a hand-made workspace link to the Claude agent folder: "This needs an agent agnostic
solution - for codex, antigravity and claude".

## Context
ADR 0412 defined the typed workers as Claude Code agent files only; Codex and Antigravity workers got none of the
limits, and the workspace folder reached the types through links made by hand.

## Decision
- Each worker type has one neutral source, `docs/agents/types/TYPE.md`: description, tools in neutral words (shell,
  read, search, edit, write, web), compaction window, model tier and the card. `tools/agent_types.py` writes
  `.claude/agents/indemma-TYPE.md`, `.agents/agents/indemma-TYPE.md` (Antigravity) and `.codex/agents/indemma-TYPE.toml`
  (a Codex role); `tests/test_agent_types.py` fails on a stale or hand-edited file.
- `tools/status_providers.py start PROVIDER TYPE ID` starts a typed worker on any provider with the context pack as its
  prompt: Claude and Antigravity by `--agent indemma-TYPE`; Codex, whose `exec` cannot start as a role, by flags
  carrying the same card and limits (`developer_instructions`, `model_auto_compact_token_limit`, sandbox, web search).
- `tools/workspace_links.py` makes the workspace links (`.claude/skills`, `.claude/agents`, `.agents/skills`,
  `.agents/agents`, `.codex/agents`) into the workflow checkout beside the checkouts; `tools/sync_checkout.sh` runs it
  with `--advance`, so the workflow checkout follows main after every landing and sync.

## Why
One definition read by every harness; no hand step between a landed type or skill and a workspace session.

## Consequences
Revises in part ADR 0412 (where the types live). Codex reads project roles only in a trusted project folder.

## Sources
FEAT.656; docs/agents/types/; tools/agent_types.py; tools/status_providers.py; tools/workspace_links.py.
