---
id: "PERF.160"
kind: "perf"
status: "done"
priority: "P1"
area: "perf"
renamed_from: []
owner: "unassigned"
verification: {"test": "Unchanged work backs off while new work wakes immediately with bounded context and existing safety constraints"}
topic_plan: "self"
fast_check: "Run dispatch and provider tests with fake adapters and clocks"
deep_check: "Compare status output sizes and replay four hours without launching real agents"
implementers: ["01a292c6-c934-7aa3-b948-b9415db90fe7", "Board and orga"]
landed: "745793f27a12 2026-12-20"
proven: "745793f27a12 2026-12-20 test_status_dispatch.py,test_status_providers.py"
proof_landing: "745793f27a12 2026-12-20"
review: {"reviewer": "01a29449-b36b-7a11-a2f4-a640ffa6be71", "model": "Codex", "day": "2026-12-20", "scope": "fe93e2d9571c4fb0becd132a8f44d3e5ab8772951017270482f0a9723522e142", "topic": {}, "checks": {"ticket-1": ["pass", "tests/test_status_dispatch.py exercised hourly quiet checks, immediate arrivals, job endings, explicit retry, short landings, failures and both 13:00 and 22:00 local cutoffs."], "ticket-2": ["pass", "tools/status_dispatch.py limits references to ten and previous output to 500 characters. Dispatch tests retained full state, acknowledged action requests, coordinator routing and exclusive locking. Prompt retains ownership and approval checks."], "ticket-3": ["pass", "tests/test_status_providers.py exercised preferred prclaude with Haiku on hourly checks and Sonnet on changes. Codex and Claude coordinator argv use low effort. Worker defaults and provider selection order remain unchanged."], "fast_check": ["pass", "At c3386a9194 python3 -B -m unittest tests.test_status_dispatch tests.test_status_providers passed all 27 tests with fake adapters and clocks."], "deep_check": ["pass", "At c3386a9194 tools/status.py full versus --brief bytes measured 3815 vs 535 for coordinator, 4047 vs 767 for service and 39518 vs 2250 for workers. Four simulated hours of 30-second polls triggered four mock calls."], "test": ["pass", "tests/test_status_dispatch.py observed a fifth call immediately on arrival after four quiet hours, a bounded prompt with 80 oversized inputs, no dispatch on pause or lock contention and no automatic rerun after failure without changes."], "regression": ["pass", "Checked landed dispatch, service, worker status and provider callers against 745793f27a. Regression tests now wake exactly once for landing or failure during an unrelated job and keep local 13:00 across both daylight saving changes. Full status stays available without --brief."]}}
closed: "2026-12-20"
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

## Independent review 2026-12-20 · 745793f27a12 2026-12-20 · Codex · 01a29449-b36b-7a11-a2f4-a640ffa6be71

- ticket-1 pass · tests/test_status_dispatch.py exercised hourly quiet checks, immediate arrivals, job endings, explicit retry, short landings, failures and both 13:00 and 22:00 local cutoffs.
- ticket-2 pass · tools/status_dispatch.py limits references to ten and previous output to 500 characters. Dispatch tests retained full state, acknowledged action requests, coordinator routing and exclusive locking. Prompt retains ownership and approval checks.
- ticket-3 pass · tests/test_status_providers.py exercised preferred prclaude with Haiku on hourly checks and Sonnet on changes. Codex and Claude coordinator argv use low effort. Worker defaults and provider selection order remain unchanged.
- fast_check pass · At c3386a9194 python3 -B -m unittest tests.test_status_dispatch tests.test_status_providers passed all 27 tests with fake adapters and clocks.
- deep_check pass · At c3386a9194 tools/status.py full versus --brief bytes measured 3815 vs 535 for coordinator, 4047 vs 767 for service and 39518 vs 2250 for workers. Four simulated hours of 30-second polls triggered four mock calls.
- test pass · tests/test_status_dispatch.py observed a fifth call immediately on arrival after four quiet hours, a bounded prompt with 80 oversized inputs, no dispatch on pause or lock contention and no automatic rerun after failure without changes.
- regression pass · Checked landed dispatch, service, worker status and provider callers against 745793f27a. Regression tests now wake exactly once for landing or failure during an unrelated job and keep local 13:00 across both daylight saving changes. Full status stays available without --brief.
