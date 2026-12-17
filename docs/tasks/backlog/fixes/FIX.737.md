---
id: "FIX.737"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
---

# FIX.737 — Review every verify warning and counting limit (data/count_bands.json): which still mean a defect, which are stale, and lower or close each
## Goal and scope

The user, 2026-11-30 evening, when raising seat_under from 15 to 16 for package s1130j: "add a ticket to look at all warnings
and such limits". The release verify (bake/verify.py) and the package's checks carry 62 counting rows in
data/count_bands.json (base, warn, fail, why) and the rule rows; many print warn lines on every bake that nobody reads, and
several ceilings were set from one bake and only ever moved by hand.

Owned paths: data/count_bands.json, bake/count_bands.py, bake/verify.py (only the lines that report), docs for the bands.

## Acceptance

- One table (in this ticket or a doc it links) with every counting row: today's count on main's bake, its band, whether it
  is a real defect census, a report only, or stale (its census code changed, its defect class is gone).
- For each row a proposal: lower the base to today's count, turn warn into fail, drop it, or keep it with a reason. The
  user decides every widening and every drop (bands widen only by the user's word).
- Warn lines that stay say what to do about them, or move to a report that is not printed on every package.
- Rows whose census code changed with a branch (as seat_under with b11's cad6b7a45) get a rule: the branch that changes a
  census states the new count in its hand-over, so a package does not fail on a truer count.

## Validation

Read only plus a dry run of bake/verify.py on main's data/world; text and band changes go through quick_gate.

Named checks: tests/test_count_bands.py asserts that every row of data/count_bands.json has its base, warn, fail and why, and none is stale against its census.

## Decisions and evidence

- 2026-11-30: seat_under 15 -> 16 by the user (s1130j, b11's truer seat census counts 98938 S rock arch).

## Handoff / resume

Updated: 2026-11-30 Europe
Commit: none
Implemented: nothing
Validation: none
Next action: measure every counting row on main's bake and fill the table
Blockers / unverified: none
