---
id: "FIX.1758"
kind: "fix"
status: "done"
priority: "P0"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "Unresolved conflicts always block package commits"}
worker_size: "medium"
topic_plan: "self"
fast_check: "Exercise binary, text, mixed, symlink and modify/delete conflicts in disposable repositories"
deep_check: "Verify explicit scripted resolutions still work and unknown conflicts never reach commit"
implementers: ["01a2af9d-7834-72a1-b37a-bdfb61c122b3", "AGY Stage A"]
landed: "af08fa469e9b 2026-12-26"
landed_work: "55fdefd318e6"
review: {"reviewer": "Codex AGY second_review", "model": "gpt-6.3-astra high", "day": "2026-12-26", "sha": "1819a9e233ec", "verdict": "land", "check": ["test_package_conflicts.py"], "source": "storage/agy-stage-a/second-review.md, following first-review.md. Reviewed changes carried into a39515da54 with equivalent patches and a regenerated tier list. Uncached landing gate passed, storage/agy-stage-a/gate.log.", "topic": {}, "recorded_by": "01a2af9d-7834-72a1-b37a-bdfb61c122b3", "landed": "af08fa469e9b 2026-12-26"}
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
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

## Independent review 2026-12-26 · 1819a9e233ec · Codex AGY second_review

- reviewer: Codex AGY second_review
- model: gpt-6.3-astra high
- day: 2026-12-26
- sha: 1819a9e233ec
- verdict: land
- check: test_package_conflicts.py
- source: storage/agy-stage-a/second-review.md, following first-review.md. Reviewed changes carried into a39515da54 with equivalent patches and a regenerated tier list. Uncached landing gate passed, storage/agy-stage-a/gate.log.
- recorded_by: 01a2af9d-7834-72a1-b37a-bdfb61c122b3

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
