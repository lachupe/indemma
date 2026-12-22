---
id: "FIX.1189"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "A branch that a ticket record names with no Fixes or Root trailer for it fails the hand-over check, and land.sh and land_package.sh refuse it before any merge"}
topic_plan: "self"
fast_check: "tests/test_handover_check.py and tests/test_landing.py untrailed cases"
deep_check: "land.sh --sha, a package merge of origin/BRANCH and a text-only landing on scratch repositories"
implementers: ["c75224d1-dc25-47c7-b0c4-9944f29bac88"]
landed: "f9ad1e03142c 2026-12-19"
proven: "c5ccb6885bdd 2026-12-19 test_handover_check.py"
proof_landing: "f9ad1e03142c 2026-12-19"
review: {"reviewer": "coordinator-14e05a7e4465", "model": "Gemini Helium (Medium)", "day": "2026-12-19", "scope": "1429b6f0576a06c8a9242a15d29a44edc527e151a6219949f49716bfd3b18c8a", "topic": {}, "checks": {"ticket-1": ["pass", "tools/handover_check.py:check_trailers reuses tools/land_stages.py:untrailed (exit 3 on find, 2 on unreadable records) and names missing tickets."], "ticket-2": ["pass", "tools/land.sh:375-383 refuses with exit 5 before merge/changelog/push across plain, --sha, and text-only landings (branch_base set at line 237)."], "ticket-3": ["pass", "tools/land_package.sh:229-236 drops untrailed branches before merge (plain and --resume), logs DROPPED, records in dropped, and continues."], "ticket-4": ["pass", "Fixes: or Root: satisfies the rule; FINAL status and stages outside (gate, package, baking) are skipped; docs/contracts/facts.json row landing.ticket_landed present."], "fast_check": ["pass", "Fresh read-only review ran tests.test_handover_check, tests.test_land_package (85 OK with test_godot_slot, 122.304s) and 3 untrailed tests in tests.test_landing (3 OK, 3.223s)."], "deep_check": ["pass", "Covered by the 3 scratch-repo tests in tests.test_landing (all OK) and test_land_package (stubs land_stages.py, disclosed in commit msg)."], "test": ["pass", "All untrailed tests in test_handover_check, test_land_package, and test_landing passed."], "regression": ["pass", "No blocking or should-fix findings; review notes in scratch/review-fix1189-fix1261.md. Single rule in tools/land_stages.py:untrailed."]}}
closed: "2026-12-19"
---

# FIX.1189 — Hand-over and landing refuse a ticket branch without a Fixes or Root trailer
## Goal and scope

Request: The user, 2026-12-16: "How did this happen? WE have this rule written in the very documentation and skills, isn't it?"
Outcome: tools/handover_check.py fails a branch that a ticket record names (branch: or stage gate --branch) when no commit on it carries a Fixes: or Root: trailer, and tools/land.sh / tools/land_package.sh refuse to merge such a branch instead of landing it with no stage change. Cause: the rule (FIX.791, skill indemma-gate-and-hand-over step 4) was prose only; PERF.112 291c749d3a, PERF.117 678e0d09ab, PERF.98 311da43821, PERF.105 e032032e2c and FIX.1166 ca1c176e1f landed with the id only in the subject and stayed at stage gate.
Depends on: none
Constraints: ADR 0398, FIX.791

Fact and owner: new: landing.ticket_landed (which tickets a landing lands or claims), owner tools/land_stages.py:fixes; the new rule tools/land_stages.py:untrailed is read by tools/handover_check.py, tools/land.sh and tools/land_package.sh.

## Acceptance

- A branch named by an active ticket record (`branch:` set by `stage ID gate --branch=NAME[@SHA]`, stage gate, package or baking) whose commits carry no `Fixes:` or `Root:` trailer naming that ticket fails `tools/handover_check.sh`, naming the ticket.
- `tools/land.sh` (plain, `--sha`, text only) refuses such a branch with exit 5 before the merge, and nothing reaches origin/main.
- `tools/land_package.sh` drops such a branch before merging it (plain and `--resume`), named in the log; the other branches go on.
- A branch whose record names it and whose commit carries `Fixes:` or `Root:` for the ticket lands as before; a ticket already landed (stage shots or later) or done is not asked again.

## Validation

<Use tools/task_index.py route to link topic acceptance, a fast regression test and deeper coverage or its rationale.
Name the actual checks for this ticket and any required visual or live follow-up.
For test-only proof list exact Python test filenames or smoke names here. Keep unrelated checks outside this section.>

Named checks: tests/test_handover_check.py asserts that a branch a ticket record names with no Fixes or Root trailer on any commit fails the hand-over check, and the landing refuses it.

## Decisions and evidence

Checked first: e305cdf8d8 (ADR 0398) only filed this ticket; no later commit touched the rule. The rule lives in one place,
`tools/land_stages.py untrailed` (claiming stages gate, package, baking; a record claims a landing by its branch name, its
`@sha` among the landed commits, or origin's copy of the name being merged). A record still at `fixing` never claims a
branch, so a partial landing of a ticket's branch stays possible by leaving the ticket at fixing (worker decision,
2026-12-19). New fact row `landing.ticket_landed`, owner `tools/land_stages.py:fixes`.

## Handoff / resume

Updated: 2026-12-19 CET
Commit: claude/fix-1189-1170-landing-tools-edd37c @ 0f11600603cd2cef7a4e7a6d01974ce4d25f2868
Implemented: handover_check.py check 10, land.sh refusal (exit 5, before the merge), land_package.sh drop before each
merge (plain and --resume), docs/manual/landing.md rule.
Validation: on the test machine tools/py_tests.sh over test_landing, test_handover_check, test_land_package and 7 more
modules passed (new: three land.sh cases incl. --sha text-only, a hand-over case for Fixes and Root, a package drop with
the rule stubbed).
Next action: land (merged origin/main 32c4f26a24 (facts.py merge), facts check and gate PASSED on the test machine; handover_check ok; fresh review PASS WITH NITS, no blocker).
Blockers / unverified: a real package run with an untrailed branch (package wiring tested with the rule stubbed).

## Independent review 2026-12-19 · f9ad1e03142c 2026-12-19 · Gemini Helium (Medium) · coordinator-14e05a7e4465

- ticket-1 pass · tools/handover_check.py:check_trailers reuses tools/land_stages.py:untrailed (exit 3 on find, 2 on unreadable records) and names missing tickets.
- ticket-2 pass · tools/land.sh:375-383 refuses with exit 5 before merge/changelog/push across plain, --sha, and text-only landings (branch_base set at line 237).
- ticket-3 pass · tools/land_package.sh:229-236 drops untrailed branches before merge (plain and --resume), logs DROPPED, records in dropped, and continues.
- ticket-4 pass · Fixes: or Root: satisfies the rule; FINAL status and stages outside (gate, package, baking) are skipped; docs/contracts/facts.json row landing.ticket_landed present.
- fast_check pass · Fresh read-only review ran tests.test_handover_check, tests.test_land_package (85 OK with test_godot_slot, 122.304s) and 3 untrailed tests in tests.test_landing (3 OK, 3.223s).
- deep_check pass · Covered by the 3 scratch-repo tests in tests.test_landing (all OK) and test_land_package (stubs land_stages.py, disclosed in commit msg).
- test pass · All untrailed tests in test_handover_check, test_land_package, and test_landing passed.
- regression pass · No blocking or should-fix findings; review notes in scratch/review-fix1189-fix1261.md. Single rule in tools/land_stages.py:untrailed.
