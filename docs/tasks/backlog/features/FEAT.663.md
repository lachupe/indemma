---
id: "FEAT.663"
kind: "feature"
status: "open"
priority: "P1"
area: "feature"
renamed_from: []
owner: "Board and orga"
verification: {"test": "Ticket size selects matching worker form and launch flags, default small"}
topic_plan: "self"
fast_check: "python3 -m unittest tests.test_agent_types tests.test_task_index"
deep_check: "Check generated forms and landing gate, no runtime changes"
implementers: ["01a292c6-c934-7aa3-b948-b9415db90fe7", "Board and orga"]
stage: "handed-over"
branch: "feat/663-worker-sizes-1220"
worktree: "mume3d"
stage_note: "78 tests passed. Typed workers and board jobs receive ticket size."
assignment: {"session": "01a292c6-c934-7aa3-b948-b9415db90fe7", "name": "Board and orga", "machine": "archalpha", "worktree": "mume3d", "branch": "feat/663-worker-sizes-1220", "started": "2026-12-20T09:53:32Z"}
---

# FEAT.663 — Three worker sizes (120k, 250k, 400k): the ticket estimates its size, the dispatcher and context pack pick the worker
## Goal and scope

Request: the user, 2026-12-17 (relayed by Performance): "May be have a 3 sizes of workers? You can anticipate the "size" of the
upcoming problem, assign right workers to each task". Limits, the user's answer in Orga: "120k 250k 400k".
Outcome: each worker type (fixer, reviewer, reader, map-editor) exists in three sizes by compaction window (small 120k, medium 250k,
large 400k); a ticket records a size estimate; `tools/context_pack.py TYPE ID` and the dispatcher (tools/status_providers.py) start
the worker of that size; a worker that outgrows its size hands over WIP and the next round goes one size up.
Depends on: FEAT.656 (neutral type definitions; generated Claude/Codex/Antigravity forms).
Constraints: ADR 0412 and its amendment 2026-12-17; one owner of the sizes (the neutral definitions); no comments in code.

## Acceptance

- Sizes defined once in the neutral type source; every harness form generated with its window (where a harness has no window
  setting, record what it does instead).
- A ticket field for the size estimate, read by context_pack and the dispatcher; default when absent: small.
- The worker card says how to hand over when outgrowing a size, and the next round's size.

## Validation

tests/test_agent_types.py covers three sizes per type, context pack selection, missing or invalid size and dispatcher arguments. tests/test_task_index.py covers ticket metadata. Check the generated forms with tools/agent_types.py --check.

## Decisions and evidence

Evidence: PERF.146 needed four fresh 120k fixers in a row; FEAT.655 step B stopped at 120k after its first piece.

## Handoff / resume

Updated: 2026-12-17 CET
Next action: implement after FEAT.656 lands
