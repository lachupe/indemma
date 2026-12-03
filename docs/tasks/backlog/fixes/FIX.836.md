---
id: "FIX.836"
kind: "fix"
status: "needs-verification"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "e869397a2377 2026-12-03"
stage: "shots"
stage_note: "landed 2026-12-03; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply"
---

# FIX.836 — facts.py merge: two merge bases give a virtual base with conflict markers; fall back to a real merge base

## Goal and scope

The FEAT.463 re-merge of 2026-12-03 (main b2b3526b0 into feat/report-button-463) had two merge bases (932113188,
cfce085d5). Git's stage 1 was then a virtual base whose docs/contracts/facts.json held conflict markers, and
`tools/facts.py merge` stopped on a JSONDecodeError (line 1094). The same would stop land_package.sh's step 2 for any
branch that merged main twice. Asked for by the coordinator.

## Acceptance

- merge_in_tree() tries the index's base, then each real merge base (`git merge-base --all HEAD MERGE_HEAD`), and takes
  the first that parses and merges cleanly; a real row conflict still raises MergeConflict.

## Handoff / resume

Updated: 2026-12-03 CET
Commit: fix/merge-base-and-regex-noise
Implemented: tools/facts.py merge_in_tree(): bases() and merged()
Validation: tests/test_facts_merge.py test_two_merge_bases_merge_by_a_real_base (fails on the old merge_in_tree, passes now)
Next action: land
Blockers / unverified: none
