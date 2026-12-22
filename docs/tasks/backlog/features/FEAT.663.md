---
id: "FEAT.663"
kind: "feature"
status: "done"
priority: "P1"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {"test": "Ticket size selects matching worker form and launch flags, default small"}
topic_plan: "self"
fast_check: "python3 -m unittest tests.test_agent_types tests.test_task_index"
deep_check: "Check generated forms and landing gate, no runtime changes"
implementers: ["01a292c6-c934-7aa3-b948-b9415db90fe7", "Board and orga"]
landed: "f94fedcbb8cf 2026-12-20"
proven: "30ecfd36139e 2026-12-20 test_agent_types.py,test_task_index.py"
proof_landing: "f94fedcbb8cf 2026-12-20"
review: {"reviewer": "01a292eb-c562-76a2-b361-5d0643a296a7", "model": "GPT-6", "day": "2026-12-20", "scope": "d576bbd758b1250b0bcf7d6cb11ab9d84937928fb50f8e218b86f3c614bccdaa", "topic": {}, "checks": {"ticket-1": ["pass", "docs/agents/types/sizes.json supplies 120000, 250000 and 400000. tools/agent_types.py generates all four roles with Claude and Codex limits. Worker card documents the Antigravity checkpoint prompt."], "ticket-2": ["pass", "tools/task_index.py accepts worker_size through new, route and set. context_pack.worker and status_workers default to small, and status_providers.start passes the selected form to the launcher."], "ticket-3": ["pass", "docs/agents/worker-card.md requires a checkpoint and next step, small to medium, medium to large and splitting large work."], "fast_check": ["pass", "Gate proof 30ecfd36139e records passing test_agent_types.py and test_task_index.py."], "deep_check": ["pass", "python3 tools/agent_types.py --check passed on main. Gate at 30ecfd36139e covers landing d61b887779."], "test": ["pass", "tests/test_agent_types.py exercises an absent size, medium and large for three providers, checks Codex flags and board prompt, and rejects invalid sizes."], "regression": ["pass", "Small keeps existing role names. Generated forms retain the neutral tools and card. Verified that FIX.1308 restores gate evidence for these generated TOML files on the original range."]}}
closed: "2026-12-20"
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

## Independent review 2026-12-20 · f94fedcbb8cf 2026-12-20 · GPT-6 · 01a292eb-c562-76a2-b361-5d0643a296a7

- ticket-1 pass · docs/agents/types/sizes.json supplies 120000, 250000 and 400000. tools/agent_types.py generates all four roles with Claude and Codex limits. Worker card documents the Antigravity checkpoint prompt.
- ticket-2 pass · tools/task_index.py accepts worker_size through new, route and set. context_pack.worker and status_workers default to small, and status_providers.start passes the selected form to the launcher.
- ticket-3 pass · docs/agents/worker-card.md requires a checkpoint and next step, small to medium, medium to large and splitting large work.
- fast_check pass · Gate proof 30ecfd36139e records passing test_agent_types.py and test_task_index.py.
- deep_check pass · python3 tools/agent_types.py --check passed on main. Gate at 30ecfd36139e covers landing d61b887779.
- test pass · tests/test_agent_types.py exercises an absent size, medium and large for three providers, checks Codex flags and board prompt, and rejects invalid sizes.
- regression pass · Small keeps existing role names. Generated forms retain the neutral tools and card. Verified that FIX.1308 restores gate evidence for these generated TOML files on the original range.
