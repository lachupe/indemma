---
id: "FIX.1179"
kind: "fix"
status: "needs-verification"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
landed: "8db7e1c3b700 2026-12-16"
review: {"reviewer": "Stabilize evidence review, Sonnet worker list 00", "model": "Claude Sonnet", "day": "2026-12-23", "sha": "53801977dd", "verdict": "land", "check": ["test_found_review.py", "test_found_fresh.py"], "source": "storage/topics/stabilize-1223/verdicts-00.md; the named tests ran green on 53801977dd on 2026-12-23", "landed": "8db7e1c3b700 2026-12-16", "topic": {}, "recorded_by": "unregistered"}
stage: "live"
stage_note: "Missing to close: the builder's name, to know the review is independent (ticket_review.py attribute FIX.1179 --session=NAME)"
implementers: ["session of commit 36251f81da, name not recorded"]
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

Slice 1 (2026-12-16, branch fix/1179-found-owner-1216): the user, after hearing what main still lacks: "Ok, sounds solid. Let fable review, before merging, please." and "If it gets rewritten, it gets rewritten. Get it in shape and order now. Start the worker".
Merged fix/found-transactional-write, then fix/found-trigger-followups, on main e18d6b3431 (no conflicts); on top: the refresh's restore always re-stamps the run record's md5 for the restored found.json, found_refresh.sh keeps found.next.json in the state it puts back, the journal holds absolute paths, the found tool's unused review filters are gone, found_review.py, found_layer.py and layout_found.py stay authoring triggers (the refresh now accepts through them).
Validation: test_found_review, test_found_fresh, test_land_package (29 passed); found_review_smoke, found_tool_smoke passed; gate in the hand-over.
Next: a Fable review before merging (the user's word), then PLEASE LAND; no bake.

Slice 2 (2026-12-16, Fable review of 36251f81da: HOLD; the coordinator, on the user's "Get it in shape and order now": fix all five findings).
The found.tx.json journal is gone: accept and reject write the spaces layer, the diff, the run record and found.json last, scratch only in .found/; an exception or an interrupt puts back what was replaced, a kill leaves a record whose md5 is not found.json's ("run again"), so nothing older comes back over a newer run (rule test). The refresh's transaction is found_review keep / put-back / drop, called by found_refresh.sh around the Godot refresh and the equivalence check; found_tool.gd restore() and the shell's backup loop are deleted. The Python authoring triggers are the import closure of found_review and found_fresh (rule test). The Godot tool's moved review/accept/reject/status verbs, its decide() proxy and their filters are gone (accept_all() is the refresh's one call; the smokes call Python themselves).
Boundary: this ticket makes Python the one writer of found decisions. found.json is still also written by the Godot `run` (the header refresh with nothing to review) and `bake-input` (the `bake` section); recount, validate, ensure_facts, diff_text, read_diff and review_lines still exist in both languages. Moving those is not in this ticket.

Slice 3 (2026-12-16, Fable re-review of aa74e5e12a: LAND-WITH-NOTES): the run record is written first, so a kill at any replace is answered with "run again" or changed nothing (the test kills at each replace of an accept and a reject); keep gives a token that put-back and drop require, and found_refresh.sh puts back on INT/TERM. R2-3 (the landing's found phase has no put-back after a red) is not this ticket.

Slice 4 (2026-12-16, landing gate red): test_code_one_rule forbids code_files() outside bake/needs.py and bake/shared/manifest.py; the found triggers' import closure is now manifest.module_trigger_paths(), beside NEEDS BAKE's code_trigger_paths().

## Branch notes 2026-12-16 (branch cleanup)

Branches fix/found-transactional-write and fix/found-trigger-followups (and fix/found-single-owner, contained in the first) are worth landing; none is deleted by this record.

## Independent review

Reviewer: Fable, 2026-12-16. Judged SHA: c6e73153ea. That is older than what landed: the landed commit 8db7e1c3b7 was made on top of it. Verdict: LAND, after a HOLD and a LAND-WITH-NOTES. Original: <storage>/branch-review-1216/review-1179-fable.md.

## Independent review 2026-12-23 · 53801977dd · Stabilize evidence review, Sonnet worker list 00

- reviewer: Stabilize evidence review, Sonnet worker list 00
- model: Claude Sonnet
- day: 2026-12-23
- sha: 53801977dd
- verdict: land
- check: test_found_review.py, test_found_fresh.py
- source: storage/topics/stabilize-1223/verdicts-00.md; the named tests ran green on 53801977dd on 2026-12-23
- recorded_by: unregistered
