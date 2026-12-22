---
id: "FIX.856"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "282cc6ef5640 2026-12-03"
proven: "af322a2076bc 2026-12-03 test_jobs_wait.py,test_landing.py"
closed: "2026-12-03"
---

# FIX.856 — tools/job.sh splits a quoted argument with a space (--session "Release train" became two words; land.sh exit 5 with an empty log)
## Goal and scope

`tools/job.sh start land-847c -- tools/land.sh ... --session "Release train" --gate` stored the command with the quoting lost; land.sh saw "train" as an unknown argument and exited 5 with an empty log in 0 s. Writing `"--session=Release train"` worked. job.sh must keep each argument whole (printf %q or an argv file), and a job that dies before writing anything should leave its stderr in the log.

Fact and owner: none (tools)

## Acceptance

- A job started with an argument holding a space receives it as one argument (a tools test).
- An early exit leaves its message in the job's log.

## Validation

The tools test named above; quick_gate.

## Decisions and evidence

Filed by the coordinator, 2026-12-03; evidence: storage/jobs/land-847c.job and .log (empty).

## Handoff / resume

Updated: 2026-12-03 CET
Commit: branch fix/landing-tools-wide
Implemented: tools/job.sh records the command with printf %q (an argument with a space reads back whole) and the
detached job's log always ends with "job.sh: NAME ended with exit CODE after S s: COMMAND". land.sh names a value option
written with a space (`--sha X`, `--session X`: "takes its value as --sha=VALUE"), exit 5.
Finding: job.sh never split the argument (a test proves it); land-847c's record shows `--sha d8380d815 --name f847 --session
Release train`: land.sh refused `--sha` (space form) as an unknown argument. Why that message did not reach the log was
not reproduced (locally stderr reaches it); the end line now makes an empty log impossible.
Validation: tests/test_jobs_wait.py (two tests), tests/test_landing.py test_a_value_option_with_a_space_is_named_before_anything_runs.
Blockers / unverified: the empty log of land-847c itself.
Next action: land (between packages)
