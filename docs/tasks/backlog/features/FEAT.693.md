---
id: "FEAT.693"
kind: "feature"
status: "done"
priority: "P1"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {"test": "All 23 affected Python unit test modules, agent_types check, and quick_gate.sh --landing pass."}
topic_plan: "self"
fast_check: "python3 -m unittest tests.test_task_index tests.test_status_board tests.test_status_page tests.test_status_reconcile tests.test_agent_skills tests.test_agent_types"
deep_check: "Full landing gate covers 23 affected Python unit tests, agent_types check, and skills check; no world bake needed."
implementers: ["Ticket stages and backlog audit", "agy-20c1b974"]
landed: "a49d2c669475 2026-12-20"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# FEAT.693 — Explicit in-progress and handed-over ticket stages, pickup metadata, and script-only ticket workflow
## Goal and scope

Request: User request 2026-12-20: separate explicit "in progress" (picked up, work started) and "handed over" (finished, handed to coordinator to land) ticket stages on tickets and the board; record session name, worktree and branch on pickup and set owner to the picking-up session; adjust skills so all ticket work goes through the skills and underneath them through scripts; audit all mapedit, fix, feature and perf tickets.
Outcome: Replace canonical stages `fixing`/`gate` with `in-progress`/`handed-over` (keeping read/CLI aliases for compatibility); add `pickup`, `handover`, `release`, `supersede`, and `note` subcommands to `tools/task_index.py`; sanitize session names via `status_store.clean_name()`; include worktree basename in `status_store.place()`; strip leftover stage fields on `done`/`superseded`; enforce pickup metadata on active work stages; surface In progress and Handed over separately on CLI and web board with assigned owner, worktree, and branch; update ticket skills, docs, and generated agent types.
Depends on: none
Constraints: ADR 0379 (revised in part by ADR 0441), ADR 0400 (records on `ledger`), ADR 0412 (generated agent types via `tools/agent_types.py`), ADR 0371 (review before closure).

Fact and owner: tools/task_index.py:set_stage, tools/status_store.py:place, tools/status_board.py:counts, tools/status_page.py:tickets.

## Acceptance

- Canonical ticket stages include `in-progress` and `handed-over` (with legacy aliases `fixing` and `gate` accepted on read and CLI); `pickup`, `handover`, `release`, `supersede`, and `note` subcommands publish directly to `ledger`.
- `pickup` and `handover` require and record sanitized session name, worktree basename (never an absolute path), and branch, and set `owner` to the picking-up session; `release`, `done`, and `superseded` clear all stage fields and reset session-assigned `owner` to `unassigned`.
- `status_board.py` and `status_page.py` show In progress and Handed over separately with assigned owner, worktree, and branch, and `/ticket/<ID>` shows Assigned, Session, Worktree, Branch, and Stage note.
- Ticket skills, `AGENTS.md`, `docs/agents/issue-tracker.md`, `docs/agents/worker-card.md`, and generated agent types direct all ticket work through the ticket skills and scripts.
- Existing Python tests and new tests for the new stages, metadata enforcement, board views, and reconciliation pass.

## Validation

Fast and land checks:
- `test_task_index.py`
- `test_status_board.py`
- `test_status_page.py`
- `test_status_reconcile.py`
- `test_status_workers.py`
- `test_status_store.py`
- `test_status_topic.py`
- `test_agent_efficiency.py`
- `test_handover_check.py`
- `test_fixes_trailer.py`
- `test_stage_evidence.py`
- `test_ask_user.py`
- `test_blocked_on_user.py`
- `test_accept.py`
- `test_verification_routes.py`
- `test_agent_skills.py`
- `test_agent_types.py`
- `test_records.py`
- `test_code_map.py`
- `test_no_shadowed_imports.py`
- `test_undefined_names.py`
- `test_gate_syntax.py`
- `test_tools_conventions.py`

## Decisions and evidence

- ADR 0441 (2026-12-20): revises ADR 0379 in part per the user's explicit request.
- Test-only change to tools, tests, skills, and docs; no world bake needed.

## Handoff / resume

Updated: 2026-12-20 CET
Commit: feat/ticket-stages-pickup-1220
Implemented: canonical `in-progress`/`handed-over` stages with legacy aliases, `pickup`/`handover`/`release`/`supersede`/`note` subcommands, sanitized names and worktree basenames, separate board tiles and lists, updated skills/docs/agent types.
Validation: pending full unittest + `quick_gate.sh --landing`.
Next action: land branch, then migrate active `fixing`/`gate` records on `ledger` to `in-progress`/`handed-over`.
Blockers / unverified: none

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
