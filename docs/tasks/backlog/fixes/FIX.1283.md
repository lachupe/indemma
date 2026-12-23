---
id: "FIX.1283"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "land_stages mark advances package tickets to baking without setting landed, skills and fixer card match ledger and pickup fixing stage"}
topic_plan: "self"
fast_check: "python3 -m unittest tests.test_records tests.test_land_package tests.test_agent_types tests.test_agent_skills"
deep_check: "tools/quick_gate.sh --landing (tools/docs only, no bake)"
landed: "64358287b30f 2026-12-19"
implementers: ["463dedd3-6e37-4dea-8700-09130f7a0ea1"]
review: {"reviewer": "Stabilize evidence review, Sonnet worker list 01", "model": "Claude Sonnet", "day": "2026-12-23", "sha": "53801977dd", "verdict": "land", "check": ["test_records.py"], "source": "storage/topics/stabilize-1223/verdicts-01.md; the named tests ran green on 53801977dd on 2026-12-23", "landed": "64358287b30f 2026-12-19", "topic": {}, "recorded_by": "unregistered"}
closed: "2026-12-23"
---

# FIX.1283 — Ticket pipeline stages: move package tickets to baking in land_package.sh, update indemma-run-batch for ledger, and add fixing stage at pickup to fixer card and gate skill
## Goal and scope

Request: User (2026-12-19): "Do not forget to update and move ticket state, when you work on tickets. Check if the skills we usually move, also for landing etc work properly with ticket states." Followed by: "1 use latest, or fix / 2 improve, coordinator should likely set the tickets to 'landed'? / yes, fix them".
Outcome:
1. Update `.claude/skills/indemma-run-batch/SKILL.md` to drop stale pre-`ledger` `feed:` text-only landing instructions and document `package`, `baking`, and `land_stages.py` (`landed:` + `shots`/closed) accurately.
2. Add `tools/land_stages.py mark` (advancing open `Fixes:` tickets to `package` or `baking` on `ledger` without setting `landed:` or changing `status`, never backwards) and invoke it in `tools/land_package.sh` when a package runs (`--stage=baking`).
3. Add `stage ID fixing` at pickup to `docs/agents/types/fixer.md` (and regenerate harness agent files with `tools/agent_types.py`) and `.claude/skills/indemma-gate-and-hand-over/SKILL.md`.
Constraints: ADR 0400 (records live on `ledger`, never `main`), FIX.791 (stages never move backwards; `landed:` is written only by `land_stages.py` on actual landing).

Fact and owner: none (workflow skills and landing-stage tool).

## Acceptance

- `tools/land_stages.py mark --base=BASE --head=HEAD --stage=baking --note=...` moves open `Fixes:` tickets whose current stage is before `baking` to `baking` on `ledger`, leaves `landed:` unset and `status` unchanged, and never moves a ticket backwards.
- `tools/land_package.sh` calls `tools/land_stages.py mark --stage=baking` after merging package branches (non-fatal if `ledger` is busy).
- `.claude/skills/indemma-run-batch/SKILL.md` reflects `ledger`-based `land_stages.py feed` and `package`/`baking`/`shots` transitions.
- `docs/agents/types/fixer.md` (plus generated agent files) and `.claude/skills/indemma-gate-and-hand-over/SKILL.md` instruct workers to run `task_index.py stage ID fixing` at pickup.

## Validation

tests/test_records.py, tests/test_land_package.py, tests/test_agent_types.py, tests/test_agent_skills.py.

## Decisions and evidence

Audit of 2026-12-19: `land.sh` already sets `landed: <sha> <day>` and moves `Fixes:` tickets to `shots` (or closes test-only tickets) via `tools/land_stages.py` on `ledger`, but `land_package.sh` never moved tickets to `baking`, `indemma-run-batch` still referenced pre-`ledger` `land.sh --no-tests` for `feed:`, and the fixer card / gate skill omitted `stage ID fixing` at pickup.

## Handoff / resume

Updated: 2026-12-19 (CET)
Commit: 64358287b3 (fix/1283-ticket-stage-workflow-1219)
Implemented: `tools/land_stages.py mark` (`package`/`baking` on `ledger`, never backwards, no `landed:`/status change) wired into `tools/land_package.sh`; `indemma-run-batch/SKILL.md` updated for `ledger` `feed` and `package`/`baking`/`shots`; pickup `stage ID fixing` added to `docs/agents/types/fixer.md` (regenerated harness files) and `indemma-gate-and-hand-over/SKILL.md`.
Validation: `tests.test_records`, `tests.test_land_package`, `tests.test_agent_types`, `tests.test_agent_skills` (51/51 OK); `quick_gate.sh --landing` PASSED (199 Python modules, 0 failed); independent review Verdict LAND.
Next action: coordinator landing (landing-tool branch, no bake needed).
Blockers / unverified: none

## Branch fix/land-mark-landed-1219 (7f6d4d36cf), checked 2026-12-23: not to be landed

Held 2026-12-19 by review (board 62a7c35f5860). Since then main replaced the code it patches: land_stages.stage_one settles by the closing rule (ADR 0521), which decides when a re-landed ticket goes back to shots. Its other half marks Root: tickets as landed, against the current rule that only Fixes: lands a ticket and a root stays open (FIX.791; gate-and-hand-over skill); main's mark never moves Root tickets into package or baking, so the tool leaves none stuck.

## Independent review 2026-12-23 · 53801977dd · Stabilize evidence review, Sonnet worker list 01

- reviewer: Stabilize evidence review, Sonnet worker list 01
- model: Claude Sonnet
- day: 2026-12-23
- sha: 53801977dd
- verdict: land
- check: test_records.py
- source: storage/topics/stabilize-1223/verdicts-01.md; the named tests ran green on 53801977dd on 2026-12-23
- recorded_by: unregistered
