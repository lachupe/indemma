---
id: "FIX.1558"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "mume-9f"
verification: {"scenario": "With thousands of moved files the landing decides the same as with ten"}
topic_plan: "self"
fast_check: "a test of the predicates over a large list"
deep_check: "none"
review: {"reviewer": "indemma-reviewer agent, fresh context, wrote none of it", "model": "opus", "day": "2026-12-23", "sha": "ae9d46233230", "verdict": "land", "check": ["test_pipe_into_grep_quiet.py"], "source": "<storage>/topics/bugfixing-1223/review-land.md; review started by the Bugfixing session, which led the builder", "topic": {}, "recorded_by": "8b106d6d-3a5f-5385-ba46-db3b17e390f5"}
implementers: ["8b106d6d-3a5f-5385-ba46-db3b17e390f5", "Bugfixing", "a worker led by the Bugfixing session", "mume-9f"]
stage: "handed-over"
branch: "fix/1558-1516-landing-1223@ae9d462332"
worktree: "mume3d-bf-land"
stage_note: "gate and handover_check green; review LAND (Opus)"
assignment: {"session": "8b106d6d-3a5f-5385-ba46-db3b17e390f5", "name": "mume-9f", "machine": "archalpha", "worktree": "mume3d-bf-land", "branch": "fix/1558-1516-landing-1223@ae9d462332", "started": "2026-12-23T17:23:23Z"}
---

# FIX.1558 — land.sh: printf or git piped into grep -q under pipefail reads a found match as none on large lists; a retest can be skipped
## Goal and scope

Request: found 2026-12-23 while fixing FIX.1557 (the user: "Go over the whole log of the current session, fix all error").
Outcome: the landing scripts read a list of any size right.
Evidence: `printf '%s\\n' "${list[@]}" | grep -q PATTERN` under `set -o pipefail` reads as no match when grep leaves before printf has
written everything; in sync_checkout.sh 199 of 200 tries on 1848 files. The same form: tools/land.sh lines 277, 525-555, 729, 731, 749,
757 and tools/land_package.sh 339, 482 (at be9342e04f; the git | grep -q ones by reading, not measured). Line 729 decides moved_code.
Also: land.sh's own fast-forward of the shared checkout does not ask sync_checkout.sh's guard for a running game.
Depends on: FIX.1557 (the form that works: grep -q PATTERN <(printf ...)).
Constraints: the landing's decisions on small lists stay.

## Acceptance

- Each predicate answers the same for ten files and for thousands.
- The shared checkout's code does not move while a game runs from it.

## Validation

Fast: a test of the predicates over a list of thousands of paths. Deep: none.

## Note 2026-12-23

Read at 4b883223d7 on 2026-12-23 (nothing run): the piped form stands in tools/land.sh 277, 525, 526, 542, 543, 551, 555, 729, 731, 749, 757, tools/land_package.sh 346 and 503, and also in tools/lib/conflict_resolvers.sh 2 and 6, which the ticket does not list. Outside the landing: quick_gate.sh 302 and 305, preview_bake.sh 282-283, found_refresh.sh 33, perf_tour.sh 44, tests/run_all.sh 327, tools/hooks/pre-commit 37 and 45.

## Independent review 2026-12-23 · ae9d46233230 · indemma-reviewer agent, fresh context, wrote none of it

- reviewer: indemma-reviewer agent, fresh context, wrote none of it
- model: opus
- day: 2026-12-23
- sha: ae9d46233230
- verdict: land
- check: test_pipe_into_grep_quiet.py
- source: <storage>/topics/bugfixing-1223/review-land.md; review started by the Bugfixing session, which led the builder
- recorded_by: 8b106d6d-3a5f-5385-ba46-db3b17e390f5
