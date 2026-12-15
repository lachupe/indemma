---
id: "FIX.1176"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "Startup succeeds and subsequent recordings preserve dependency invalidation"}
topic_plan: "self"
fast_check: "Force cross-thread import during recorder teardown"
deep_check: "Exercise isolated board imports and subsequent dependency invalidation"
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
