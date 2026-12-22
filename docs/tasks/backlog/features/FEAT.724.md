---
id: "FEAT.724"
kind: "feature"
status: "open"
priority: "P1"
area: "feature"
renamed_from: []
owner: "Bake"
verification: {"scenario": "With a named test gone, a step without its line, or a Godot step the page does not name, tests.test_bake_rules_page turns red (tried by the reviewer); the command prints the contract of all 36 steps", "judgement": "A fresh reviewer holds every rule against the code and the cited decision"}
topic_plan: "self"
fast_check: "tests.test_bake_rules_page"
deep_check: "fresh review of the whole page"
stage: "handed-over"
branch: "docs/bake-rules-1222@dd34bf42de"
worktree: "mume3d-bakerules"
stage_note: "Reviewed (LAND). Text, one printing command and tests; no bake. Conflicts with prep/nobake4-1222 are settled in merge/bake-rules-1222 @ ff954bbced"
assignment: {"session": "2745cdd2-aab8-5221-8987-7075e448bfa1", "name": "Bake", "machine": "archalpha", "worktree": "mume3d-bakerules", "branch": "docs/bake-rules-1222@dd34bf42de", "started": "2026-12-22T03:11:45Z"}
implementers: ["2745cdd2-aab8-5221-8987-7075e448bfa1", "Bake"]
review: {"reviewer": "a fresh review agent (REVIEW-724)", "day": "2026-12-22", "sha": "dd34bf42de", "verdict": "land", "check": ["test_bake_rules_page.py"], "source": "<storage>/bake-review-1221/checks/rules/REVIEW-724.md: two looks, then dd34bf42de confirmed", "topic": {}, "recorded_by": "2745cdd2-aab8-5221-8987-7075e448bfa1"}
---

# FEAT.724 — The rules for bake steps and bake code stand on one page, each with what holds it
## Goal and scope

Request: the user, 2026-12-22: "Add one more critical point to your work - Make sure to state exact rules in the documents for bake code, steps etc."
Outcome: one page, `docs/contracts/bake-rules.md`, owns the rules for bake steps and bake code. Every rule has a number, exact words, what holds it (the
runner, a named test, or a reviewer) and the decision it comes from. Every agent that touches the bake is sent there by its first instructions.
Today the rules stand in about twenty decisions, in test names and in two describing pages that are partly out of date.
Depends on: none. Related: FEAT.586 (the rebuild of the bake), ADR 0526 (this page), ADR 0525 (kept results).
Constraints: the page sets no rule against a decision in force; new rules are named as new in ADR 0526. No bake: only `bake/tools/`, tests and documents change.
Not in scope: cleaning the two describing pages from top to bottom; it follows when the branches that change them have landed.

Fact and owner: none decided.

## Acceptance

- Every rule names what holds it and where it comes from; a test fails when a named test is gone, when a step has no line, or when a step starts Godot that the page
  does not name.
- Where the code still breaks a rule, the page says so and names the ticket that ends it.
- One command prints what a step may read and must write, from the recipe itself, so that no copied table can go out of date.
- AGENTS.md, the workers' card, the reviewer's card and the folder `bake/` point to the page.
- The test that forbids tools in bake code reads all of `bake/`, not only the files at its top (14 of 656).
- No step wakes: no file that a step runs changes.

## Validation

Fast: `tests.test_bake_rules_page`, `tests.test_bake_layering`, `tests.test_bake_folders`, `tests.test_agent_types`, `tests.test_project_audit`. Each new check was broken on
purpose once and noticed it. Deeper: a fresh reader holds every rule of the page against the code and the cited decision. No bake.

## Decisions and evidence

- ADR 0526: the page, and which rules are new. ADR 0525: kept results, decided by the Bake session on the user's word "Ok, your decision on this one".
- `<storage>/bake-review-1221/STUDY.md`: the study behind the list of what is not true yet.

## Handoff / resume

Updated: 2026-12-22 (Europe/Berlin)
Commit: branch docs/bake-rules-1222
Implemented: page, command, tests and pointers
Validation: the tests above
Next action: a fresh review, then hand over
Blockers / unverified: none

## Independent review 2026-12-22 · dd34bf42de · a fresh review agent (REVIEW-724)

- reviewer: a fresh review agent (REVIEW-724)
- day: 2026-12-22
- sha: dd34bf42de
- verdict: land
- check: test_bake_rules_page.py
- source: <storage>/bake-review-1221/checks/rules/REVIEW-724.md: two looks, then dd34bf42de confirmed
- recorded_by: 2745cdd2-aab8-5221-8987-7075e448bfa1
