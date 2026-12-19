---
id: "FIX.1285"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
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
