# 0507 — Fresh agents by job, defined once as typed workers, loading only what the job needs
Status: accepted
Date: merged 2026-12-21; decisions 2026-11-28 to 2026-12-22   Decided by: the user
Tags: process, agents, skills, sessions, tooling   Tickets: FEAT.392, FEAT.654, FEAT.656, FEAT.663, FEAT.694

## Evidence
> We do not need all tools from the start for all agents. We need to define types of workers and possibly scripts that prepare context for specific types. (2026-12-17, 0412)
> This needs an agent agnostic solution - for codex, antigravity and claude (2026-12-17, 0418)
> Keep one Codex skill index and load individual skills on demand (2026-12-20, 0442)

## Context
A fresh session started at 66-72k tokens before any work, and every call re-reads the whole context (0412). Rules on when to
start an agent and on which model lived in one provider's private memory (0160).

## Decision
**Which job runs where** (from 0160)
- The table and rules are in [agent workflow, "Fresh agents and models"](../agent-workflow.md#fresh-agents-and-models), with each
  skill's `Runs:` line. Where they differ from 0455 (below), 0455 holds. In short: short jobs that need the session's context
  run in the session; the coordinator's landing jobs are never delegated; briefed, checkable work goes to a fresh subsession
  in its own worktree; unknown-cause diagnosis and cross-system or bake code to the strong tier; an independent judgement
  (verifier, adviser, review) to a fresh agent on the strong tier at high effort; the adviser tier for a call that would stop
  a ticket or before a paid special-place model.
- Every launch names its model. A reviewer may be another session of the same model when no other is available (0371).
- At most two workers and one adviser at once, for workers a session starts itself. This does not cap a subsession's quick
  workers; the user set no number of subsessions, and the few that are independent run at once (0455). The user controls the subsessions directly for now (2026-12-22). Workers the board starts follow the user's
  limit (0397, now ADR 0510).
- A worker that hits a limit or outgrows its brief is replaced by a fresh one with a state note, never resumed.
- Skill front matter `model` and `context: fork` are not used until tried, since Codex reads only the `Runs:` line.

**Main sessions and subsessions** (0455, which stays its own record and names the models)
- A main session holds its topic, the plan, the discussion with the user and the checks of results. The work runs in
  subsessions.
- A subsession gets one bounded job on the strong tier at medium effort, higher only for hard refinement. It may start quick
  workers on the standard tier whenever it needs them. Machine limits still bound what they run.
- For now Codex only generates images: no reviews, coding, reading or coordination (the user, 2026-12-22: "This is temporary, just now"). It stays in the worker tools below but is not
  started as a worker. DeepSeek is not used until the user says otherwise.

**Types** (from 0412, 0418)
- Workers start as one of the types fixer, reviewer, reader, map-editor: their own tools, no project instructions.
- Each type has one neutral source, `docs/agents/types/TYPE.md`: description, tools in neutral words, compaction window, model
  tier and the card. `tools/agent_types.py` writes the Claude, Antigravity and Codex forms. `tests/test_agent_types.py` fails
  on a stale or hand-edited file.
- `tools/status_providers.py start PROVIDER TYPE ID` starts a typed worker on any provider with the context pack as its prompt.
  Codex, whose `exec` cannot start as a role, gets the same card and limits by flags. Codex reads project roles only in a
  trusted folder.
- The first prompt is `tools/context_pack.py TYPE ID`: the worker card, the ticket brief with acceptance and decisions, and the
  Python tests covering the files involved.
- Three sizes by compaction window: small 120k (a bounded bug, a reading, a review), medium 250k (a change over a few files),
  large 400k (a multi-file change hard to split). The ticket records its size; the
  context pack and the dispatcher start the worker of that size. A worker that outgrows it hands over WIP and
  the next round starts one size up.
- Board-started Claude workers run without connected services (`--strict-mcp-config`, no `mcp__*` tools).

**Skills load on demand**
- Every project skill carries `disable-model-invocation: true`; the user can still start it as `/<name>`. AGENTS.md names the
  skill groups in one paragraph, docs/agents/skills.md each skill in one line. A worker reads the one SKILL.md it needs
  (from 0412).
- Codex sees only `indemma-index` under `.agents/skills`, which leads to docs/agents/skills.md. Claude keeps the individual
  links (from 0442).
- `tools/workspace_links.py` makes the workspace links into the workflow checkout. `tools/sync_checkout.sh` runs it with
  `--advance`, so that checkout follows main after every landing and sync (from 0418).

**Writing for agents** (from 0412)
- One concept per file, a short summary that links to the details, index files that say what each link is for.
- The reviewer always checks simplicity, acceptance and tests, and adds a focused check only where the diff touches shared bake
  code, contracts, landing tools or concurrency.

## Why
What every session loads at the start is paid on every call (0412). Ten parallel workers once made the coordinator a merge
router, and resumed workers re-read whole transcripts (0160).

## Consequences
Stands with ADR 0206 (the adviser role), 0371 (now ADR 0511) and proposal 0253.

## Replaces
- 0160: carried, except the reviewer selection (0371), the cap for board-started workers (0397), and the standard tier for
  briefed work and the cap on a subsession's quick workers (0455).
- 0412: carried, except where the types live (0418) and Codex's skill listing (0442).
- 0418: carried; Codex is no longer started as a worker (0455).
- 0442: carried whole.
- 0455 is not replaced: it stays a record of its own.

## Sources
ADRs 0160, 0412, 0418, 0442, read with 0371, 0397 and 0455.
