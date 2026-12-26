---
id: "FIX.1760"
kind: "fix"
status: "open"
priority: "P0"
area: "fix"
renamed_from: []
owner: "AGY Stage A"
verification: {"test": "src/runtime/profile/profile_knowledge.gd must report invalid existing knowledge, prevent overwrites and preserve valid saves and legacy formats."}
worker_size: "medium"
topic_plan: "self"
fast_check: "Exercise malformed and non-object knowledge with visits and flush"
deep_check: "Check save on switch, exit and background paths, valid legacy and missing files"
review: {"reviewer": "Codex AGY second_review", "model": "gpt-6.3-astra high", "day": "2026-12-26", "sha": "1819a9e233ec", "verdict": "land", "check": ["profile_knowledge_invalid_smoke"], "source": "storage/agy-stage-a/second-review.md, following first-review.md. Reviewed changes carried into a39515da54 with equivalent patches and a regenerated tier list. Uncached landing gate passed, storage/agy-stage-a/gate.log.", "topic": {}, "recorded_by": "01a2af9d-7834-72a1-b37a-bdfb61c122b3"}
implementers: ["01a2af9d-7834-72a1-b37a-bdfb61c122b3", "AGY Stage A"]
stage: "handed-over"
branch: "fix/agy-stage-a@55fdefd318e623a23572766c091e9806b3f9aed3"
worktree: "mume3d-agy-stage-a"
stage_note: "Supersedes nq0305 input, repaired runner provenance, 50 preflight checks and refreshed landing gate passed."
assignment: {"session": "01a2af9d-7834-72a1-b37a-bdfb61c122b3", "name": "AGY Stage A", "machine": "archalpha", "worktree": "mume3d-agy-stage-a", "branch": "fix/agy-stage-a@55fdefd318e623a23572766c091e9806b3f9aed3", "started": "2026-12-26T02:19:31Z"}
---

# FIX.1760 — Preserve unreadable character knowledge across saves

## Goal and scope

AGY Stage A, user request of 2026-12-26. “Go ahead with Stage A. Open the four tickets, fix them and add regression tests.
Use worker models wisely, pick model for each task yourself. Make sure to use workers”

src/runtime/profile/profile_knowledge.gd must report invalid existing knowledge, prevent overwrites and preserve valid saves and legacy formats.

## Acceptance

- Exercise malformed and non-object knowledge with visits and flush.
- Check save on switch, exit and background paths, valid legacy and missing files.

## Validation

tests/profile_knowledge_invalid_smoke.gd provides automated regression coverage for both outcomes above, with isolated fixtures and no live character.

## Decisions and evidence

Independent triage of revision 7f443584cd, Stage A (knowledge). Preserve unrelated behaviour.

## Independent review 2026-12-26 · 1819a9e233ec · Codex AGY second_review

- reviewer: Codex AGY second_review
- model: gpt-6.3-astra high
- day: 2026-12-26
- sha: 1819a9e233ec
- verdict: land
- check: profile_knowledge_invalid_smoke
- source: storage/agy-stage-a/second-review.md, following first-review.md. Reviewed changes carried into a39515da54 with equivalent patches and a regenerated tier list. Uncached landing gate passed, storage/agy-stage-a/gate.log.
- recorded_by: 01a2af9d-7834-72a1-b37a-bdfb61c122b3
