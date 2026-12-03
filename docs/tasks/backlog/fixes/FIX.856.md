---
id: "FIX.856"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "tools (coordinator)"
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
Commit: none
Implemented: nothing
Validation: none
Next action: build the fix with the tools test
Blockers / unverified: none
