---
id: "FIX.1176"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "mume-9f"
verification: {"test": "Recorder callbacks from several threads during start-up imports never see a cleared tool"}
topic_plan: "self"
fast_check: "test_code_ran.py"
deep_check: "tools/quick_gate.sh --landing"
review: {"reviewer": "indemma-reviewer agent, fresh context, wrote none of it", "model": "opus", "day": "2026-12-23", "sha": "8be2a663db47", "verdict": "land", "check": ["test_code_ran.py"], "source": "<storage>/topics/bugfixing-1223/review-1176.md; review started by the Bugfixing session, which led the builder", "topic": {}, "recorded_by": "8b106d6d-3a5f-5385-ba46-db3b17e390f5"}
implementers: ["8b106d6d-3a5f-5385-ba46-db3b17e390f5", "Sonnet worker of the Bugfixing session", "mume-9f"]
stage: "handed-over"
branch: "fix/bugfixing-bake-1224@c1f8fc92f97a207eb6070ddd837dace134eeeaa5"
worktree: "mume3d-bf-1176"
stage_note: "In the Bugfixing group for the next bake, handed to Bake. Reviewed LAND."
assignment: {"session": "8b106d6d-3a5f-5385-ba46-db3b17e390f5", "name": "mume-9f", "machine": "archalpha", "worktree": "mume3d-bf-1176", "branch": "fix/bugfixing-bake-1224@c1f8fc92f97a207eb6070ddd837dace134eeeaa5", "started": "2026-12-23T23:56:38Z"}
---

# FIX.1176 — Keep recorder callbacks safe during concurrent board startup imports
## Goal and scope

The Status board owner reported startup failure in message 0e8d99dc54ca on 2026-12-16 and requested “Please track startup race separately with Bake owner.” Keep this separate from FIX.1175. Respect the Bake pause.

Investigate the lifetime of monitoring callbacks across threads during recorder setup and teardown. Preserve the code dependency tracking required by ADR 0314 and service startup under ADR 0368. No registry row names bake/shared/code_ran.py. Check ownership under ADR 0212 before implementation.

## Acceptance

- Force an import on another thread during recorder activity and teardown. Startup completes on the first attempt without a callback using a released tool.
- A later recording still captures executed dependencies. Changing a recorded dependency invalidates the kept result. No exception suppression or service restart counts as proof.

## Validation

Use a synchronized regression fixture in tests/test_code_ran.py and check tests/test_code_one_rule.py and tests/test_status_service.py. Exercise the import path in isolation without starting a second dispatcher.

## Decisions and evidence

At 212c63ba61 the service journal at 2026-12-15 23:41:56 UTC shows status_page importing agent_efficiency and agent_cost. The recorder entered _started then _defer at bake/shared/code_ran.py line 269. Reading _TOOL[0] raised IndexError. The service recovered automatically. The precise interleaving remains unproven.

## Handoff / resume

2026-12-16 CET. Open for Bake owner triage on authorized resumption. Independent review required before closure.

## Independent review 2026-12-23 · 8be2a663db47 · indemma-reviewer agent, fresh context, wrote none of it

- reviewer: indemma-reviewer agent, fresh context, wrote none of it
- model: opus
- day: 2026-12-23
- sha: 8be2a663db47
- verdict: land
- check: test_code_ran.py
- source: <storage>/topics/bugfixing-1223/review-1176.md; review started by the Bugfixing session, which led the builder
- recorded_by: 8b106d6d-3a5f-5385-ba46-db3b17e390f5
