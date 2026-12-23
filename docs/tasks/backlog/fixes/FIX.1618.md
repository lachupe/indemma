---
id: "FIX.1618"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
---

# FIX.1618 — Landing deletes the landed branches on GitHub
## Goal and scope

Request: the user, 2026-12-23, in a disk cleanup session: "Why don't we delete branches right after landing?" and then "Yes, add it".
Outcome: after its push, tools/land.sh deletes on GitHub each branch whose tip the landing brought to main. A branch with newer
commits, a branch already at main before the landing, and throwaway branches that never land are left alone.
Constraints: a failed deletion never fails a landing; ADR 0513 and 0515 landing flow unchanged.

## Acceptance

- The landed branch and a branch merged into it are gone from origin after the landing, named with their commit in the output.
- A branch with a commit that did not land, and a branch at the old main, stay.

## Validation

tests/test_landing.py

## Handoff / resume

Updated: 2026-12-23
Commit: e0924674c7 (fix/delete-landed-branches)
Implemented: drop_landed_branches in tools/land.sh, one test, one line in docs/manual/landing.md.
Validation: tests/test_landing.py 82 passed on the test machine; the new test fails without the change.
Next action: fresh review, gate, hand over.
Blockers / unverified: no real landing has run it yet.
