---
id: "PERF.160"
kind: "perf"
status: "open"
priority: "P1"
area: "perf"
renamed_from: []
owner: "Board and orga"
verification: {"test": "Unchanged work backs off while new work wakes immediately with bounded context and existing safety constraints"}
topic_plan: "self"
fast_check: "Run dispatch and provider tests with fake adapters and clocks"
deep_check: "Compare status output sizes and replay four hours without launching real agents"
implementers: ["01a292c6-c934-7aa3-b948-b9415db90fe7", "Board and orga"]
stage: "handed-over"
branch: "perf/coordinator-tokens-1220"
worktree: "mume3d"
assignment: {"session": "01a292c6-c934-7aa3-b948-b9415db90fe7", "name": "Board and orga", "machine": "archalpha", "worktree": "mume3d", "branch": "perf/coordinator-tokens-1220", "started": "2026-12-20T16:25:09Z"}
---

# PERF.160 — Reduce coordinator tokens spent on unchanged requests and running jobs
## Goal and scope

User on 2026-12-20 asked “Try to o[timize tokens usage by coordinator in general. Low models, less runs, less read and write tokens”. Retain Small Arch preference and existing coordinator safety constraints in ADR 0368.

## Acceptance

- Suppress five-minute repeats on unchanged requests and running jobs without losing new work, completion, retry or bake window wakes.
- Limit repeated input and reporting. Preserve complete status for operators, action ownership, explicit requests and the dispatch lock.
- Use cheaper routine checks and lower coordinator reasoning effort where supported without changing worker models or the selected provider order.

## Validation

tests/test_status_dispatch.py and tests/test_status_providers.py cover dispatch, quiet clocks, changes, bounded input and provider choices. Compare the CLI output sizes and replay a quiet four hours.

## Decisions and evidence

The 05:00–09:00 CET sample had 45 runs and 1,262,622 tokens excluding cache reads. status.coordinator_run stays owned by tools/status_dispatch.py:tick.

## Note 2026-12-20

Independent prelanding review LAND at 745793f27a. All 27 dispatch and provider tests passed. Landed and FAILED outcomes now wake once during unrelated work. Both Berlin clock changes retain 13:00 local. Four quiet hours trigger four checks, with immediate new work. Brief worker status measured 2250 bytes versus 39518 full. Provider order, worker models, permissions and run lock preserved. Formal review follows landing.
