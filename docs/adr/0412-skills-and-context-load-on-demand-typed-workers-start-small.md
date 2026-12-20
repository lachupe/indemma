# 0412 — Skills and context load on demand; typed workers start small
Status: accepted, revised in part by 0418, 0442
Date: 2026-12-17   Decided by: the user
Tags: process, sessions, tooling   Tickets: FEAT.654

## Evidence
The user, 2026-12-17: "we need to cut down on our context. We do not need all tools from the start for all agents.
We need to define types of workers and possibly scripts that prepare context for specific types." Later: "Skills should
be split in groups, agents.md should contain a small description of the group only. Only if the worker or session
needs the skill, it shall go and fetch the full one." and "Also see if we can apply some if deksdens principles".

## Context
On 2026-12-17 a fresh session on the test machine started at 66-72k tokens before any work; the skill listing alone
was about 34k characters, the instruction files and memory index about 28k. Model calls re-read the whole context, and
subagents (most calls since 2026-12-16) inherited all of it. Measured in FEAT.654.

## Decision
- Every project skill carries `disable-model-invocation: true`: its description is not in the starting context, and
  the user can still start it as `/<name>`. AGENTS.md names seven skill groups in one paragraph;
  docs/agents/skills.md names each skill in one line under its group; a worker reads the one SKILL.md it needs.
- Workers start as one of the agent types (indemma-fixer, -reviewer, -reader, -map-editor; where they live: revised by ADR 0418):
  their own tools, no project instructions (`omitClaudeMd`), compaction at 120k tokens.
- A worker's first prompt is `tools/context_pack.py TYPE ID`: the worker card (docs/agents/worker-card.md), the ticket
  brief with its acceptance and decisions, and the Python tests covering the files involved.
- Board-started Claude workers run without connected services (`--strict-mcp-config`, no `mcp__*` tools).
- From deksden's memory bank: one concept per file, a short summary that links to the details, index files that say
  what each link is for. The reviewer always checks simplicity, acceptance and tests, and adds a focused check only
  where the diff touches shared bake code, contracts, landing tools or concurrency.

## Why
Each model call re-reads the whole context; what every session and worker loads at the start is paid on every call.

## Consequences
Until ADR 0442, Codex lists `.agents/skills` descriptions; it reads the same index. Refines ADR 0160 (fresh agents and models).

## Sources
FEAT.654; AGENTS.md; docs/agents/skills.md; docs/agents/worker-card.md; .claude/agents/; tools/context_pack.py;
github.com/deksden/deksden-flow (.memory-bank/mbb).

## Amendment 2026-12-17: three worker sizes
The user (relayed by Performance, then answered in Orga): "May be have a 3 sizes of workers? You can anticipate the "size" of the
upcoming problem, assign right workers to each task"; the limits chosen: "120k 250k 400k". Every worker type comes in three sizes by
its compaction window: small 120k (a bounded bug, a reading, a review), medium 250k (a change over a few files), large 400k (a
multi-file change hard to split, e.g. a bake pipeline or runtime rework). A ticket records its size estimate; the context pack and
the dispatcher start the worker of that size; a worker that outgrows its size hands over WIP and the next round starts one size up.
Implementation: FEAT.663 (on the neutral type definitions of FEAT.656).
