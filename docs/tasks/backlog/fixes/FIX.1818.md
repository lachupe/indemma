---
id: "FIX.1818"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "AGY Stage E"
verification: {"test": "test_release_publish.py"}
worker_size: "medium"
topic_plan: "self"
fast_check: "test_release_publish.py"
deep_check: "Simulate partial publication and failed deletion against a local bucket"
implementers: ["01a2af9d-7834-72a1-b37a-bdfb61c122b3", "AGY Stage E"]
stage: "in-progress"
branch: "fix/agy-e-batch"
worktree: "mume3d-agy-e-batch"
stage_note: "Verified failure paths, isolated regression work"
assignment: {"session": "01a2af9d-7834-72a1-b37a-bdfb61c122b3", "name": "AGY Stage E", "machine": "archalpha", "worktree": "mume3d-agy-e-batch", "branch": "fix/agy-e-batch", "started": "2026-12-26T09:29:38Z"}
---

# FIX.1818 — Keep obsolete release chunks recoverable across interrupted publication

## Goal and scope

User, 2026-12-26

> Go ahead with the next stage, skipping performance. Verify the findings, open tickets for the confirmed ones, fix them at the root cause and add regression tests. Use workers and pick the models yourself.

Keep obsolete release chunks recoverable across interrupted publication. Preserve normal operation. No performance changes or bake.

## Acceptance

- Preserve a retryable cleanup journal before switching manifests and recheck all protected references on retry.
- Exercise the failure and the successful path without a live game.

## Validation

tests/test_release_publish.py and Simulate partial publication and failed deletion against a local bucket.

## Decisions and evidence

AGY remaining audit checked against 1806083aea. See storage/agy-stage-e/ops.md for the trace and proof.
