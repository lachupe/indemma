---
id: "FIX.1758"
kind: "fix"
status: "open"
priority: "P0"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "Unresolved conflicts always block package commits"}
worker_size: "medium"
topic_plan: "self"
fast_check: "Exercise binary, text, mixed, symlink and modify/delete conflicts in disposable repositories"
deep_check: "Verify explicit scripted resolutions still work and unknown conflicts never reach commit"
---

# FIX.1758 — Stop package merges on unresolved conflicts

## Goal and scope

AGY Stage A, user request of 2026-12-26. “Go ahead with Stage A. Open the four tickets, fix them and add regression tests.
Use worker models wisely, pick model for each task yourself. Make sure to use workers”

tools/land_package.sh must stop on every unmerged index entry left after explicit resolvers, even with no markers and empty rerere output.

## Acceptance

- Exercise binary, text, mixed, symlink and modify/delete conflicts in disposable repositories.
- Verify explicit scripted resolutions still work and unknown conflicts never reach commit.

## Validation

tests/test_package_conflicts.py provides automated regression coverage for both outcomes above, with isolated fixtures and no live character.

## Decisions and evidence

Independent triage of revision 7f443584cd, Stage A (land). Preserve unrelated behaviour.
