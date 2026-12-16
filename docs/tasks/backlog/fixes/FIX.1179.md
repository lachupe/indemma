---
id: "FIX.1179"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
---

# FIX.1179 — Found tool: one Python owner for decision writing and freshness, written as one rollback-safe bundle (branches fix/found-transactional-write, fix/found-trigger-followups)
## Goal and scope

Request: branch review 2026-12-16 found two finished branches on the found tool (found layer authoring) with no ticket.
Outcome: the Godot duplicates of the found tool's decision writing and freshness (tools/found_gd/steps/found_review.gd, most of found_tool.gd) are removed so Python (bake/layout_py found_review.py, found_fresh.py) is the one owner; the found refresh writes spaces, found, diff and run as one bundle with a found.tx.json journal and .bak snapshots, rolling back on a mid-write failure or on the next start; found_refresh.sh takes its watched paths from `found_fresh --authoring-paths` (one list) and land_package.sh checks that command's exit status and rejects an empty list (main still has the `mapfile < <(...)` form at land_package.sh:342).
Constraints: ADR 0212 (one owner per fact); found tooling is not a bake input, so no bake.

Fact and owner: the found decision writer and its freshness: owner bake/layout_py (found_review.py, found_fresh.py).

## Acceptance

- Only the Python owner writes found decisions; found_review.gd's duplicate is gone.
- A failure in the middle of a found write leaves the previous files, and the next start restores them.
- land_package.sh refuses an empty or failed authoring-paths list.

## Validation

Python: test_found_review (new, +57 on the branch), test_found_fresh, test_land_package; smokes found_review_smoke and found_tool_smoke by name.

## Decisions and evidence

Branches on origin (verdicts 2026-12-16, both merge cleanly with main at that time): `fix/found-transactional-write` @ 6882d36aa3 (carries the older `fix/found-single-owner`, c0e6d21c3a and 0013c738a6, which must not land alone) and `fix/found-trigger-followups` @ 7c549e0636 (1 commit, 5 files, +49/-13; follows main's 801fb2c94a). Land transactional first; both touch found_fresh.py, so check the small overlap.

## Handoff / resume

Updated: 2026-12-16
Commit: none on main
Implemented: nothing on main; both branches are worth landing (rebase, then run the tests above)
Validation: none run in this cleanup
Next action: rebase fix/found-transactional-write on main and land it, then fix/found-trigger-followups
Blockers / unverified: main's found refresh changed on 2026-12-14 (80691dd5f7..801fb2c94a); re-run the merge check

## Branch notes 2026-12-16 (branch cleanup)

Branches fix/found-transactional-write and fix/found-trigger-followups (and fix/found-single-owner, contained in the first) are worth landing; none is deleted by this record.
