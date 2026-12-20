---
id: "FIX.1188"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "Board tests pass when run inside a live agent session with INDEMMA_* env vars set"}
topic_plan: "self"
fast_check: "tests/test_status_board.py"
deep_check: "none: test env isolation"
implementers: ["agy-ca702afd"]
stage: "gate"
branch: "fix/1188-board-tests-env-leak-1220"
stage_note: "quick_gate --landing PASS, 315/315 live-env PASS, fresh review PASS; NO BAKE"
assignment: {"session": "agy-ca702afd", "machine": "archalpha", "started": "2026-12-20T09:15:43Z"}
---

# FIX.1188 — Board tests fail when run inside a live agent session: the session's INDEMMA_* variables leak into the status tests
## Goal and scope

Request: coordinator finding 2026-12-16 (board note 3aef3fc29180): "status tests fail under a live session env (main 18 fails, clean env OK); worth a FIX ticket."
Outcome: the status board tests give the same result inside a live agent session as in a clean shell. Each test that runs tools/status.py starts from an environment without the session's identity, so a red in a session is a real red. Not in scope: changing how live sessions set these variables.
Depends on: none
Constraints: AGENTS.md principle 1 (fix at the source: one place builds the test environment, not one test at a time); principle 2.

Fact and owner: status tests' process environment; owner tools/status.py tests (tests/test_status_*.py).

## Acceptance

- `python3 -m unittest tests.test_status_board tests.test_status_dispatch tests.test_status_messages tests.test_status_followup` passes with INDEMMA_SESSION_ID, INDEMMA_SESSION_NAME and INDEMMA_WAKE set to a live session's values, as it does with them unset.
- One shared helper gives the status tests their environment and drops every INDEMMA_* session variable; a check forbids a status test that passes os.environ through unfiltered.

## Validation

tests/test_status_board.py, tests/test_status_messages.py, tests/test_status_dispatch.py, tests/test_status_followup.py run inside a coordinator session and in `env -i`-like clean env.

## Decisions and evidence

Reproduced 2026-12-16 on the test machine at main e18d6b3431 inside a coordinator run: 19 failures of 68 (test_status_messages.Commands mostly, plus test_status_board.Queue.test_the_job_runner_records_the_session_and_cleans_the_owner_record). With every INDEMMA_* variable unset: OK. Without INDEMMA_SESSION_ID alone: 7 failures; with only INDEMMA_SESSION_NAME kept: 6; with only INDEMMA_WAKE kept: 1. INDEMMA_STATUS_REPO, INDEMMA_HARNESS and INDEMMA_COORDINATOR_RUN do not change the result. Also tools/status.py sets CLAUDE_CODE_SESSION_ID from the hello record when absent, a second identity source to check.

## Handoff / resume

Updated: 2026-12-16 CET
Commit: none
Implemented: nothing yet
Validation: none
Next action: a worker adds the shared clean-environment helper for status tests
Blockers / unverified: none
