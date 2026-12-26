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
implementers: ["01a2af9d-7834-72a1-b37a-bdfb61c122b3", "AGY Stage A"]
stage: "in-progress"
branch: "fix/agy-stage-a"
worktree: "mume3d-agy-stage-a"
stage_note: "Integrate four independently tested fixes for review"
assignment: {"session": "01a2af9d-7834-72a1-b37a-bdfb61c122b3", "name": "AGY Stage A", "machine": "archalpha", "worktree": "mume3d-agy-stage-a", "branch": "fix/agy-stage-a", "started": "2026-12-26T00:00:08Z"}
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
