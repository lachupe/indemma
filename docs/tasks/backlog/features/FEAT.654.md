---
id: "FEAT.654"
kind: "feature"
status: "done"
priority: "P1"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {}
landed: "52609e699e5a 2026-12-17"
implementers: ["bd5b4bb8-3ae3-5b43-b4f3-73012f7f6485"]
review: {"reviewer": "independent reviewer (not named)", "day": "2026-12-17", "sha": "52609e699e", "verdict": "land", "check": ["test_agent_skills.py", "test_context_pack.py"], "source": "<storage>/reviews/claude/feat-worker-context-1217.md, Re-review @ 52609e699e: VERDICT LAND", "landed": "52609e699e5a 2026-12-17", "topic": {}, "recorded_by": "de1f7735-7aa1-43a8-b8e6-bbcdf0609d17"}
closed: "2026-12-22"
---

# FEAT.654 — Worker profiles and context packs: typed workers start small
## Goal and scope

Request: the user, 2026-12-17: "we need to cut down on our context. We do not need all tools from the start for all
agents. We need to define types of workers and possibly scripts that prepare context for specific types. How could
this be done? Also our main context probably grew too big anyways?" Then "Yes, please. Go for the board fixes and
context improvements.", "Skills should be split in groups, agents.md should contain a small description of the group
only. Only if the worker or session needs the skill, it shall go and fetch the full one." and "Also see if we can apply
some if deksdens principles".
Outcome: skills on demand by group; typed workers with their own tools and a generated first prompt; board-started
Claude workers without connected services. Excluded: the user's own plugins and memory index (outside the repo),
Codex's skill listing.
Depends on: none
Constraints: ADR 0412 (new), ADR 0160 (fresh agents and models), the skill link rule in tests/test_agent_skills.py.

Fact and owner: none; agent tooling, no facts.json row.

## Acceptance

- No project skill description is in a fresh session's starting context (`disable-model-invocation: true` on each);
  `/indemma-<name>` still starts it.
- AGENTS.md names the seven groups in one paragraph; docs/agents/skills.md lists every skill once under a group.
- `.claude/agents/indemma-{fixer,reviewer,reader,map-editor}.md` exist with their tools, `omitClaudeMd: true` and
  `autoCompactWindow: 120000`.
- `tools/context_pack.py TYPE ID` prints the worker card, the ticket brief and the covering Python tests; an unknown
  type is refused.
- Board-started Claude workers run with `--strict-mcp-config` and no `mcp__*` tools.

## Validation

tests/test_agent_skills.py, tests/test_context_pack.py. Follow-up measure: the first-turn context of a fresh session
and of a typed worker, before and after (transcript usage).

## Decisions and evidence

Evidence: storage/coordinator/agent-context-1217/plan.md (2026-12-17: fresh session 66-72k tokens; skill listing
34k characters; instructions 28k). Decision: ADR 0412, the user. deksden-flow memory bank: one concept per file,
summary and detail files, annotated indexes.

## Handoff / resume

Updated: 2026-12-17 CET
Commit: branch feat/worker-context-1217
Implemented: see Acceptance
Validation: pending
Next action: gate and hand over
Blockers / unverified: the token saving is measured after landing

## Independent review

Reviewer: an independent reviewer (not named), 2026-12-17. Judged SHA: 52609e699e. That is the landed commit. Verdict: LAND, second round. Original: <storage>/reviews/claude/feat-worker-context-1217.md.

## Independent review 2026-12-17 · 52609e699e · independent reviewer (not named)

- reviewer: independent reviewer (not named)
- day: 2026-12-17
- sha: 52609e699e
- verdict: land
- check: test_agent_skills.py, test_context_pack.py
- source: <storage>/reviews/claude/feat-worker-context-1217.md, Re-review @ 52609e699e: VERDICT LAND
- recorded_by: de1f7735-7aa1-43a8-b8e6-bbcdf0609d17
