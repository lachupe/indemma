---
id: "FIX.651"
kind: "fix"
status: "needs-verification"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
stage: "user"
stage_note: "verified 2026-12-02: its smoke passes on main (UI Fixes' --no-cache triage, storage/tmp/reds-triage); test-red ticket, user to close"
proven: "272b8c6a953d 2026-12-02 local_spaces_smoke"
landed: "b1114585f423 2026-12-04"
---

# FIX.651 — Bree: the displaced rule's 191 rooms not as the smoke expects for a walled town (local_spaces_smoke)
## Goal and scope

local_spaces_smoke's Bree check: the displaced rule's space (mume:5449420) drawn as a walled town portal of 191 rooms, its own plus the buildings nested in it, its parent the world. On the s1125s map it claims 195 rooms (142 of its own, 53 nested) and its parent reads empty, not the world.

## Acceptance

- The check asserts the rule (a walled town portal whose rooms are its own or its nested buildings', parent the world), not a room count of one map (AGENTS.md principle 2); and Bree's parent is the world.
- The KNOWN FIX.651 line is gone and the `check` is hard again.

## Validation

Godot smoke `local_spaces_smoke` (tests/run_all.sh --out=DIR local_spaces_smoke): the KNOWN FIX.651 line gone, then the check made hard again (drop its entry from the smoke's known list, or restore the `check`).

## Decisions and evidence

Red in the s1125s gate (new map nazgum-faine 2026-11-25; storage/tmp/indemma-gate-795396); not known on main. The 191 is a count of the old map (the new map adds rooms to Bree); the empty parent needs a look. Made report-only on 2026-11-25 (the user: exact checks that block landings become warnings).

## Handoff / resume

Updated: 2026-11-25 (Europe)
Commit: fix/map1125-gate (the check made report-only)
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: nothing yet; the check reports KNOWN FIX.651
Validation: none
Next action: find the cause and fix it
Blockers / unverified: none

### Slice lane5a (2026-12-03, branch fix/lane5a-towns)

The check pinned one map's room count (191 claimed). Replaced by the rule it stood for, and hard again (the KNOWN FIX.651
branch is gone): Bree (the displaced rule's space, mume:5449420) is a portal with the town icon, its parent the world, and
every room it claims is its own or a nested building's (by hand, or by the house/keep/cave/tower rules, or a stack/nook),
each exactly once; and it claims more than its own rooms. The parent read empty in s1125s; the parent clause is part of
the hard check now, so a wrong parent fails. tests/local_spaces_smoke.gd only.
