---
id: "FIX.1759"
kind: "fix"
status: "open"
priority: "P0"
area: "fix"
renamed_from: []
owner: "AGY Stage A"
verification: {"test": "tools/test_cache.py and tools/py_tests.sh must preserve distinct skip outcomes, invalidate old unsafe passes and account for relevant binary, native, services and Python inputs."}
worker_size: "medium"
topic_plan: "self"
fast_check: "Exercise skip versus pass in shared and isolated results and native artifact changes in coarse and traced keys"
deep_check: "Prove real passes can be reused while untracked inputs, map, bake or interpreter changes cannot give stale Python passes"
implementers: ["01a2af9d-7834-72a1-b37a-bdfb61c122b3", "AGY Stage A"]
stage: "in-progress"
branch: "fix/agy-stage-a"
worktree: "mume3d-agy-stage-a"
stage_note: "Integrate four independently tested fixes for review"
assignment: {"session": "01a2af9d-7834-72a1-b37a-bdfb61c122b3", "name": "AGY Stage A", "machine": "archalpha", "worktree": "mume3d-agy-stage-a", "branch": "fix/agy-stage-a", "started": "2026-12-26T00:00:08Z"}
---

# FIX.1759 — Keep skips and stale native or Python results out of test passes

## Goal and scope

AGY Stage A, user request of 2026-12-26. “Go ahead with Stage A. Open the four tickets, fix them and add regression tests.
Use worker models wisely, pick model for each task yourself. Make sure to use workers”

tools/test_cache.py and tools/py_tests.sh must preserve distinct skip outcomes, invalidate old unsafe passes and account for relevant binary, native, services and Python inputs.

## Acceptance

- Exercise skip versus pass in shared and isolated results and native artifact changes in coarse and traced keys.
- Prove real passes can be reused while untracked inputs, map, bake or interpreter changes cannot give stale Python passes.

## Validation

tests/test_cache_safety.py provides automated regression coverage for both outcomes above, with isolated fixtures and no live character.

## Decisions and evidence

Independent triage of revision 7f443584cd, Stage A (cache). Preserve unrelated behaviour.
