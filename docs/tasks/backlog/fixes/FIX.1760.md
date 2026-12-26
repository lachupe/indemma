---
id: "FIX.1760"
kind: "fix"
status: "open"
priority: "P0"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "src/runtime/profile/profile_knowledge.gd must report invalid existing knowledge, prevent overwrites and preserve valid saves and legacy formats."}
worker_size: "medium"
topic_plan: "self"
fast_check: "Exercise malformed and non-object knowledge with visits and flush"
deep_check: "Check save on switch, exit and background paths, valid legacy and missing files"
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
