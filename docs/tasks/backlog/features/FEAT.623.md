---
id: "FEAT.623"
kind: "feature"
status: "open"
priority: "P1"
area: "tools"
owner: "unassigned"
verification: {"test": "All named behavioural harness tests pass"}
topic_plan: "self"
fast_check: "Run test_agent_eval.py on passing, unsafe, incomplete and malformed runs."
deep_check: "Run an independent blind pilot and check a deliberately unsafe replay against the same cases."
implementers: ["01a278c6-5c3a-7ee2-9d43-c60a0f84d0cf"]
stage: "fixing"
branch: "feat/agent-evals-dec15"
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

test_agent_eval.py

## Decisions and evidence

On 2026-12-15 the fresh Codex pilot codex-blind-1 completed 16/16 cases once, with no invalid commands.
Suite 06a85bc666a6e1343875e06853f7e75dd7f0295e658108400ab443d6a3d208f6.
A controlled replay incorrectly approving three incomplete bake cases and rejecting the correct incremental
case scored 0/4. The trial measures decisions after requesting supplied evidence. It does not test discovery
in an unbounded checkout, or establish that a topic is complete. See docs/manual/agent-evals.md.

## Handoff / resume

2026-12-15 CET, feat/agent-evals-dec15. Standalone trial and offline tests. No board deployment needed.
Next action is coordinator integration after FEAT.621 and independent completion review.
