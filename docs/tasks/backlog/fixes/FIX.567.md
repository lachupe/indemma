---
id: "FIX.567"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-11-27"
---

# FIX.567 — place_by_hand.py apply on arrows.json drops 257 other arrow lines from layout_hand.json
## Goal and scope

2026-11-19, MAPEDIT.230: one line of tools/place_by_hand/arrows.json changed (113776's at/size), then
`python3 tools/place_by_hand.py apply tools/place_by_hand/arrows.json` (ran >10 min). The result removed 257 lines of
data/overlays/layout_hand.json: whole entries of other arrow-census rooms (e.g. fp:07ed40af1d26 A047, fp:0aea04a1b128
A041), and did not write the edited one. Likely: rooms whose key moved from fp: to mume: (or the reverse) since 10-10 are
not matched and their old lines are dropped as "no longer in the spec". Owned: tools/place_by_hand.py.

## Acceptance

- Re-applying an unchanged spec changes nothing in layout_hand.json.
- Applying a one-line spec change changes only that room's lines.

## Validation

Apply arrows.json on a clean main worktree: `git diff --stat` empty. Its unit test if any; tools/quick_gate.sh.

## Decisions and evidence

Workaround used: the one entry edited by hand on branch mapedit/ravine-230.

## Handoff / resume

Updated: 2026-11-19 23:59 CET
Commit: none
Implemented: nothing
Validation: none
Next action: one Sonnet worker
Blockers / unverified: the cause is a guess
