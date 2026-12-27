---
id: "FEAT.839"
kind: "feature"
status: "open"
priority: "P1"
area: "feature"
renamed_from: []
owner: "Board packages"
verification: {"scenario": "The live board shows one row per joined package with its hand-overs inside, and no hand-over whose work is on main"}
topic_plan: "self"
fast_check: "python3 -m unittest tests.test_status_packages tests.test_status_landings"
deep_check: "tools/py_tests.sh on all tests/test_status*.py"
implementers: ["170d0d0e-2678-44f3-bfb9-90375a0f4328", "Board packages"]
stage: "in-progress"
branch: "fix/board-packages-1227"
worktree: "agent-a6846144731904a55"
assignment: {"session": "170d0d0e-2678-44f3-bfb9-90375a0f4328", "name": "Board packages", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "agent-a6846144731904a55", "branch": "fix/board-packages-1227", "started": "2026-12-27T21:58:05Z"}
---

# FEAT.839 — The status board shows a joined package as one row with its members, and drops hand-overs already on main
## Goal and scope

Request (the user, 2026-12-27): "Can we actually update the board to show actual wide packages instead of single items, when they get grouped?"
Outcome: one row per package on the board and its page. Grouping comes from git and the package records, never a hand list.
Constraints: `landing.place` stays decided in `tools/status_landings.py:where`.

## Acceptance

- A hand-over whose commit a planned package, another hand-over or a joining branch holds stands under that row, by ancestry or because merging it changes nothing.
- The package row shows its bake label, its state and its members, on the terminal board and on the page.
- A hand-over whose merge into main changes nothing is not in Waiting and not in the plan.
- An unchanged board asks git nothing again about commits it has compared.

## Validation

<Use tools/task_index.py route to link topic acceptance, a fast regression test and deeper coverage or its rationale.
Name the actual checks for this ticket and any required visual or live follow-up.
For test-only proof list exact Python test filenames or smoke names here. Keep unrelated checks outside this section.>

## Decisions and evidence

A joining branch is one named `integration/` or `prep/` with commits in the last 48 hours and at least two hand-overs inside (the implementer's choice).

## Handoff / resume

Commit: d598234bad97 on fix/board-packages-1227
Validation: 32 Python modules passed on the test machine at that commit (status, landing kind, facts owners, file sizes, ruff, hand-over check).
Next action: independent review, landing gate, then restart the board service after the landing.
