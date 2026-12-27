---
id: "PERF.269"
kind: "perf"
status: "open"
priority: "P1"
area: "perf"
renamed_from: []
owner: "unassigned"
verification: {"measurement": "Show separate admission, pool wait and execution durations without changing scheduling or result order."}
topic_plan: "docs/plan/performance-track.md"
fast_check: "workers_smoke and job_queue_smoke check separate times, held work, cancellation and reset"
deep_check: "Compare laptop startup and walking under pool pressure with PERF.228 and inspect Adaptive ground waits"
---

# PERF.269 — Separate worker admission delay, pool queue time and execution before redistributing work
## Goal and scope

The user asked on 27 Dec 2026 “What about threading and spreading the work better?”
Measure where individual worker tasks wait during loading and movement. Keep the existing
first-run guard, admission cap, ordering and task lifetime. PERF.228 owns group priorities.

## Acceptance

- Distinguish JobQueue time before admission, time to callback after submission and work duration.
- Keep diagnostics opt-in. Show the task name, priority and submission time for correlation.
- Keep held cancellations out of completed work and report an admitted task once across joins.

## Validation

Run workers_smoke and job_queue_smoke. Compare matched starts with the laptop session.
Engine draw jobs are outside the script wrapper and need a separate probe.

## Decisions and evidence

The laptop session measured 1951 ms behind a 2001 ms urgent background group in a pool probe.
See storage/topics/perf-228-1226/cause.md. This is separate from task execution cost.

## Handoff / resume

Performance neighbours owns individual task timings. Preserve the ongoing native candidate.
