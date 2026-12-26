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
review: {"reviewer": "Codex second_a_repair", "model": "gpt-6.3-astra high", "day": "2026-12-26", "sha": "55fdefd318e6", "verdict": "land", "check": ["test_cache_safety.py"], "source": "storage/agy-stage-b/second-a.md following review-a.md, incremental preflight repair after Stage A review. All 50 previously blocked module tests passed with recording.", "topic": {}, "recorded_by": "01a2af9d-7834-72a1-b37a-bdfb61c122b3"}
implementers: ["01a2af9d-7834-72a1-b37a-bdfb61c122b3", "AGY Stage A"]
stage: "handed-over"
branch: "fix/agy-stage-a@55fdefd318e623a23572766c091e9806b3f9aed3"
worktree: "mume3d-agy-stage-a"
stage_note: "Supersedes nq0305 input, repaired runner provenance, 50 preflight checks and refreshed landing gate passed."
assignment: {"session": "01a2af9d-7834-72a1-b37a-bdfb61c122b3", "name": "AGY Stage A", "machine": "archalpha", "worktree": "mume3d-agy-stage-a", "branch": "fix/agy-stage-a@55fdefd318e623a23572766c091e9806b3f9aed3", "started": "2026-12-26T02:19:31Z"}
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

## Independent review 2026-12-26 · a6f1d52a025c · Codex AGY second_review

- reviewer: Codex AGY second_review
- model: gpt-6.3-astra high
- day: 2026-12-26
- sha: a6f1d52a025c
- verdict: land
- check: test_cache_safety.py
- source: storage/agy-stage-a/second-review.md, following first-review.md. Reviewed changes carried into a39515da54 with equivalent patches and a regenerated tier list. Uncached landing gate passed, storage/agy-stage-a/gate.log.
- recorded_by: 01a2af9d-7834-72a1-b37a-bdfb61c122b3

## Independent review 2026-12-26 · 55fdefd318e6 · Codex second_a_repair

- reviewer: Codex second_a_repair
- model: gpt-6.3-astra high
- day: 2026-12-26
- sha: 55fdefd318e6
- verdict: land
- check: test_cache_safety.py
- source: storage/agy-stage-b/second-a.md following review-a.md, incremental preflight repair after Stage A review. All 50 previously blocked module tests passed with recording.
- recorded_by: 01a2af9d-7834-72a1-b37a-bdfb61c122b3
