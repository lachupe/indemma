---
id: "FEAT.656"
kind: "feature"
status: "done"
priority: "P1"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {}
user_word: {"quote": "Close all of this", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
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

Native agent forms, probed 2026-12-17 on the edit machine:

- Claude Code 2.1.334: `.claude/agents/<name>.md`, front matter name, description, tools, omitClaudeMd,
  autoCompactWindow; `claude -p --agent NAME` starts headless as the type. Probe
  `tools/status_providers.py start claude reader FEAT.656 --task "..."`: init `tools: ['Bash','Read','Write','WebFetch']`,
  model claude-sonnet-5-5; answer "My system instructions begin 'You are an Indemma reader.'". Caveats: Glob and Grep
  (the `search` word) are not in this version's init list; the project SessionStart hook still runs and its board line
  made the reader start `tools/status.py wait` in the background, so the run outlived its answer until the 300 s timeout
  (cause: the launcher passed the launching session's environment, so the worker was neither its own session nor marked
  `INDEMMA_WAKE=adapter`, the mark tools/status.py beat already honours for board workers; now
  `status_providers.worker_environment` is the one builder for the launcher and the board worker runner; a subagent
  started in a session with the Agent tool fires SubagentStop, not Stop, and no project hook names SubagentStop);
  Re-run after the fix: rc 0 in 8 s, one turn, "Tools: Bash, Read, Write, WebFetch ... I wrote nothing.", no waiter.
  stderr "Ignoring 19 permissions.allow entries ... this workspace has not been trusted".
- Codex 0.177.4: `.codex/agents/<name>.toml` with name, description, developer_instructions, sandbox_mode,
  model_auto_compact_token_limit; keys are validated (a `bogus_key_xyz` key made the role vanish from "Available
  roles"); roles load only in a trusted project and only for spawned subagents, `codex exec` cannot start as one. So
  the launcher passes the type as flags: `--sandbox`, `-c developer_instructions=...`,
  `-c model_auto_compact_token_limit=N`, `-c web_search="live"|"disabled"` (`false` is refused: "expected string").
  Probe through the launcher: `thread.started` (the flags parsed), then `turn.failed`: "You've hit your usage limit ...
  try again at Dec 22nd". The model's behaviour as the type is unverified.
- Antigravity agy 1.5.32: `.agents/agents/<name>.md`, front matter name, description, subagent, mainAgent, tools;
  `--agent NAME`. `--print` takes the prompt as its value ("--print took "--agent" as its prompt"; a bare `--print`
  last: "flag needs an argument"), so the launcher attaches the pack as `--print=PACK` and sends nothing on stdin.
  The old `alternate_command` (`agy --print --model ...`) had the same fault: every Antigravity board worker and
  coordinator run got "--model" as its prompt. Now one place, `status_providers.prompted`, decides how a provider
  takes its prompt; `alternate_command` and `typed_command` return (argv, stdin) and the worker runner and dispatcher
  write what they get. Probe: init `"agent": "indemma-reader"`, then 429 "Individual
  quota reached ... Resets in 32h". The init list still shows all 60 tools although the type names 8 of them
  (view_file, grep_search, write_to_file, ...); whether agy enforces a type's tools at a turn is unverified.
  `--mode` offers accept-edits, auto and plan (`agy --help`); a type whose neutral tools lack `edit` (reader, reviewer)
  runs in plan mode (`agent_types.agy_mode`), the others accept-edits. Whether plan mode in print mode still lets a
  reader or reviewer write its findings file is unverified (quota).
- Launcher session ids carry a per-run suffix (`worker-reviewer-FEAT.1-<8 hex>`), so parallel runs and re-runs of one
  type on one ticket do not share a board identity.
- Workflow checkout: only land.sh's post-push sync of the shared checkout passes `tools/sync_checkout.sh --workflow`,
  and the advance runs only when that landing's diff holds `.claude/`, `.agents/` or `.codex/`, never under `--local`
  (worktree setup, the verifier, the pre-merge and package syncs no longer fetch or move it).


## Handoff / resume

Updated: 2026-12-17 CET
Commit: on feat/agent-types-neutral (see the branch head)
Next action: review, land; then Orga runs `tools/workspace_links.py --advance` once in the workspace (never run live by the worker)
Blockers / unverified: Codex and Antigravity runs as the type (both out of quota until Dec 22 / +32h); agy tool
enforcement; agy plan mode for reader/reviewer (can it write the findings file); Claude Glob/Grep absence

## Refresh 2026-12-22

Landed 2026-12-17: effcc634bf; "next action: review, land" is over. Reviewed before landing (the record did not say so): LAND (<storage>/reviews/claude/feat-656-agent-types.md). Open: the named check (tests/test_agent_types.py). Codex and Antigravity started as one of the types are still unproven.

## Closed by the user, 2026-12-25

> Close all of this

Source: in chat to Orga Small, 2026-12-25. Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
