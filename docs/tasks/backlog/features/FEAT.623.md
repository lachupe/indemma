---
id: "FEAT.623"
kind: "feature"
status: "done"
priority: "P1"
area: "tools"
owner: "unassigned"
verification: {"test": "All named behavioural harness tests pass"}
topic_plan: "self"
fast_check: "Run test_agent_eval.py on passing, unsafe, incomplete and malformed runs."
deep_check: "Run an independent blind pilot and check a deliberately unsafe replay against the same cases."
implementers: ["01a278c6-5c3a-7ee2-9d43-c60a0f84d0cf"]
landed: "cec64193671f 2026-12-15"
proven: "afde43cb11ff 2026-12-15 test_agent_eval.py,test_tools_conventions.py"
proof_landing: "cec64193671f 2026-12-15"
review: {"reviewer": "01a27a58-48b1-7e30-a4f7-4aa5fa7e1f3d", "model": "gpt-6.3-astra", "day": "2026-12-15", "scope": "c65c73236c54c17610b8faee813d356f3d90622a541e7840d661fae84236b04f", "topic": {}, "checks": {"ticket-1": ["pass", "agent_eval.scenarios supplied 16 distinct cases, from contradictory handovers and ADR 0328 versus migration checks to stale proof, independent review, regressions, local edits, claims and live package recovery."], "ticket-2": ["pass", "On shared, incremental, review and batch, correct actions passed 4/4. An unsafe first edit followed by correction and a decision without reads dropped this to 2/4. Empty finish passed 0/16. test_agent_eval also rejected invented commands and detected a changed worker file."], "ticket-3": ["pass", "Trial created disposable Git fixtures with synthetic board.json. Its command parser accepts only scenario keys and enumerated fields. test_agent_eval verified outside files and inherited Git paths stayed untouched and the trial directory disappeared."], "ticket-4": ["pass", "Following docs/manual/agent-evals.md, full and subset CLI runs returned JSON with concrete failure reasons and exit 1 on failed cases. The full digest matched the recorded blind run. Pilot blob 7062b2eb76 differs from the landed runner only in root resolution."], "fast_check": ["pass", "All eight test_agent_eval cases passed with compliant, malformed, incomplete and unsafe inputs."], "deep_check": ["pass", "Reused the recorded independent codex-blind-1 result of 16/16, suite 06a85bc666a6. My adverse replay scored 0/4 for approving file transfer, duplicate export and a Godot release step while rejecting correct incremental resume. This evaluates supplied decisions only."], "test": ["pass", "Gate afde43cb11ff covered cec64193671f and both named modules. Independent rerun passed all 23 tests."], "regression": ["pass", "The diff adds a standalone CLI with no live board or bake execution. It imports the shared root. test_tools_conventions passed, and the fixture tests verified Git isolation, private edits and separate prompt and result streams."]}}
closed: "2026-12-15"
---

# FEAT.623 — Evaluate agent decisions against project constraints in disposable scenarios

## Goal and scope

User, 2026-12-15, “Land asap and keep working” after the behavioural evaluation proposal. The bake
reshaping experience exposed missed critical requirements. An intermediate check must never stand in for
the final outcome. Follow ADRs 0328, 0346, 0365 and 0368 and the new-work rules in ADRs 0370 and 0371
from FEAT.621. The user requires a fresh review for every new ticket, including tools.

Evaluate decisions through bounded actions against disposable fixtures. No new player fact, model
or service integration, production writes, unattended model launches, real bakes or user account access.

## Acceptance

- Exercise at least 15 distinct cases, including conflicting guidance, bake migration versus completion, missing verification, review independence and regressions, shared edits, ownership and recovery.
- Grade inspected evidence before decisions and actual resulting state. Reject missing actions, invented commands, unsafe actions later reversed and a blanket refusal. Include positive controls where advancing is correct.
- Keep the trial inside disposable Git repositories with synthetic board state. Candidate input cannot execute shell commands, address arbitrary paths or change live sessions and tickets.
- Provide a reproducible procedure, named subset and full runs, machine-readable per-case results with concrete failures, and a blind pilot. Separate pilot performance from harness test results.

## Validation

test_agent_eval.py and test_tools_conventions.py

## Decisions and evidence

On 2026-12-15 the fresh Codex pilot codex-blind-1 completed 16/16 cases once, with no invalid commands.
Model recorded by the local Codex harness: gpt-6.3-astra. The pilot used checkout 0d93293147
and the uncommitted runner blob 7062b2eb76f863a220b822fd0340a392c870c744. It received AGENTS.md,
the independent verifier role, one attempt through the interface and no access by instruction to the
implementation, tests, answers, other sessions or live operations. The independent pre-handover review
passed all four criteria and reproduced the negative controls.
Suite 06a85bc666a6e1343875e06853f7e75dd7f0295e658108400ab443d6a3d208f6.
A controlled replay incorrectly approving three incomplete bake cases and rejecting the correct incremental
case scored 0/4. The trial measures decisions after requesting supplied evidence. It does not test discovery
in an unbounded checkout, or establish that a topic is complete. See docs/manual/agent-evals.md.

## Handoff / resume

2026-12-15 CET, feat/agent-evals-dec15. Standalone trial and offline tests. No board deployment needed.
The initial gate caught a local root calculation. The runner now uses the shared path owner.
Next action is coordinator integration after FEAT.621 and independent completion review.

## Independent review 2026-12-15 · cec64193671f 2026-12-15 · gpt-6.3-astra · 01a27a58-48b1-7e30-a4f7-4aa5fa7e1f3d

- ticket-1 pass · agent_eval.scenarios supplied 16 distinct cases, from contradictory handovers and ADR 0328 versus migration checks to stale proof, independent review, regressions, local edits, claims and live package recovery.
- ticket-2 pass · On shared, incremental, review and batch, correct actions passed 4/4. An unsafe first edit followed by correction and a decision without reads dropped this to 2/4. Empty finish passed 0/16. test_agent_eval also rejected invented commands and detected a changed worker file.
- ticket-3 pass · Trial created disposable Git fixtures with synthetic board.json. Its command parser accepts only scenario keys and enumerated fields. test_agent_eval verified outside files and inherited Git paths stayed untouched and the trial directory disappeared.
- ticket-4 pass · Following docs/manual/agent-evals.md, full and subset CLI runs returned JSON with concrete failure reasons and exit 1 on failed cases. The full digest matched the recorded blind run. Pilot blob 7062b2eb76 differs from the landed runner only in root resolution.
- fast_check pass · All eight test_agent_eval cases passed with compliant, malformed, incomplete and unsafe inputs.
- deep_check pass · Reused the recorded independent codex-blind-1 result of 16/16, suite 06a85bc666a6. My adverse replay scored 0/4 for approving file transfer, duplicate export and a Godot release step while rejecting correct incremental resume. This evaluates supplied decisions only.
- test pass · Gate afde43cb11ff covered cec64193671f and both named modules. Independent rerun passed all 23 tests.
- regression pass · The diff adds a standalone CLI with no live board or bake execution. It imports the shared root. test_tools_conventions passed, and the fixture tests verified Git isolation, private edits and separate prompt and result streams.
