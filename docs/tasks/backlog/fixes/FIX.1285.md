---
id: "FIX.1285"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "a shared plan under the linked docs/plan is accepted and a path leaving docs is refused"}
topic_plan: "self"
fast_check: "tests.test_verification_routes"
deep_check: "quick_gate"
implementers: ["60a59fa4-9e14-4e7b-9232-08bcdf18b42f"]
landed: "fce8df78cb13 2026-12-19"
proven: "6c40b27e0736 2026-12-19 test_records.py"
proof_landing: "fce8df78cb13 2026-12-19"
review: {"reviewer": "coordinator-f0d5badac332", "model": "Gemini Helium (indemma-reviewer)", "day": "2026-12-19", "scope": "8505fda333bdfccbb4b0b59a682751af128e1c4548ef7e944ce31fb4fcb275c1", "topic": {}, "checks": {"ticket-1": ["pass", "tools/verification_routes.py:101-102 normalizes Path(root).absolute()/plan with os.path.normpath instead of .resolve(), keeping linked docs/plan under <root>/docs while .is_file() follows the link. Verified on FIX.1170."], "ticket-2": ["pass", "tools/verification_routes.py:102-103 enforces is_relative_to(Path(root).absolute()/'docs'), suffix == '.md', and is_file(); docs/../plan.md collapses outside docs and raises ValueError."], "ticket-3": ["pass", "tools/status.py brief FIX.1170 confirms FIX.1170 is at stage=live, status=needs-verification (moved past fixing)."], "fast_check": ["pass", "Fresh reviewer ran tests.test_verification_routes: 17 tests passed."], "deep_check": ["pass", "Landed on origin/main via merge 6c40b27e07 (land/nobake1219zg-r2); total 43/43 tests passed across test_landing_kind, test_handover_check, and test_verification_routes."], "test": ["pass", "test_a_shared_plan_behind_a_linked_docs_folder_is_accepted and test_a_plan_outside_docs_is_refused both pass in tests/test_verification_routes.py."], "regression": ["pass", "Minimal 2-line change in tools/verification_routes.py:101-102; all callers (ticket_review.py:54, session_brief.py:88, verification_routes.py:122,131,165) benefit uniformly with no regressions found."]}}
closed: "2026-12-19"
---

# FIX.1285 — task_index route refuses every shared topic plan since docs/plan links to the records copy
## Goal and scope

Request: the hand-over of FIX.1189 + FIX.1170 (2026-12-19, worker note to the Laptop stabilization session): "tools/verification_routes.py requirements(): (root/plan).resolve() follows the docs/plan -> .records link and refuses any shared topic_plan, so `task_index.py route/stage FIX.1170` fails; FIX.1170 is still at stage fixing." Relayed by the Laptop stabilization session the same day as a records-link bug in `task_index route`.
Outcome: `task_index.py route ID --topic-plan=docs/plan/NAME.md` and the stage moves that read a ticket's routes accept a shared plan in docs/plan while docs/plan is a link to the records copy (ADR 0400). A path outside docs is still refused.
Depends on: FEAT.648 (records branch, links), ADR 0400.
Constraints: one reader for record paths; the check that a plan lies under docs stays.

Fact and owner: ticket routes; owner from `tools/facts.py who verification_routes.py` at pickup.

## Acceptance

- `task_index.py route` with a shared docs/plan topic plan succeeds in a checkout whose docs/plan is the records link.
- A topic plan outside docs, or not a Markdown file, is still refused.
- FIX.1170 can be moved past stage fixing once this lands.

## Validation

A Python test in a scratch checkout with the records links (tests/test_records.py fixture); named at pickup.

## Decisions and evidence

Cause as read 2026-12-19: requirements() compares `(root / plan).resolve()` with `(root / "docs").resolve()`; docs is a real folder but docs/plan resolves into `.records/docs/plan`, outside it.

## Handoff / resume

Updated: 2026-12-19 UTC
Commit: ticket only
Implemented: nothing yet
Validation: none
Next action: compare the plan's path without following the record links (or against the copy's docs too), then route FIX.1170.
Blockers / unverified: none

## Hand-over 2026-12-19 (Laptop stabilization)

Commit: fix/1285-plan-link-1219 @ 1281be57fa7279f842dd9ee5c0978e718f5ecef4
Implemented: verification_routes.requirements() checks the plan path lexically (normpath on the absolute root) instead of after resolve(), so a plan under docs is accepted through the docs/plan -> .records link and a path that leaves docs is still refused. Tests: a linked docs/plan folder is accepted; docs/../plan.md is refused.
Validation: quick_gate PASSED on the test machine (1555 s, reds shared with main: none), handover_check ok. Independent review (fresh agent): PASS WITH NITS. Nits left: Path(root).absolute() computed twice; no test for an absolute plan path outside docs or a link under docs pointing outside (accepted by design).
Next action: land.
Blockers / unverified: none.

## Independent review 2026-12-19 · fce8df78cb13 2026-12-19 · Gemini Helium (indemma-reviewer) · coordinator-f0d5badac332

- ticket-1 pass · tools/verification_routes.py:101-102 normalizes Path(root).absolute()/plan with os.path.normpath instead of .resolve(), keeping linked docs/plan under <root>/docs while .is_file() follows the link. Verified on FIX.1170.
- ticket-2 pass · tools/verification_routes.py:102-103 enforces is_relative_to(Path(root).absolute()/'docs'), suffix == '.md', and is_file(); docs/../plan.md collapses outside docs and raises ValueError.
- ticket-3 pass · tools/status.py brief FIX.1170 confirms FIX.1170 is at stage=live, status=needs-verification (moved past fixing).
- fast_check pass · Fresh reviewer ran tests.test_verification_routes: 17 tests passed.
- deep_check pass · Landed on origin/main via merge 6c40b27e07 (land/nobake1219zg-r2); total 43/43 tests passed across test_landing_kind, test_handover_check, and test_verification_routes.
- test pass · test_a_shared_plan_behind_a_linked_docs_folder_is_accepted and test_a_plan_outside_docs_is_refused both pass in tests/test_verification_routes.py.
- regression pass · Minimal 2-line change in tools/verification_routes.py:101-102; all callers (ticket_review.py:54, session_brief.py:88, verification_routes.py:122,131,165) benefit uniformly with no regressions found.
