---
id: "FIX.648"
kind: "fix"
status: "needs-verification"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
stage: "user"
stage_note: "verified 2026-12-02: its smoke passes on main (UI Fixes' --no-cache triage, storage/tmp/reds-triage); test-red ticket, user to close"
proven: "272b8c6a953d 2026-12-02 rules_build_smoke"
landed: "62b5b10ea82d 2026-12-04"
---

# FIX.648 — Entranceway (space:entranceway-home): its portal model floats 1.1 over its ground (rules_build_smoke)
## Goal and scope

The portal model of space:entranceway-home (Entranceway) floats 1.1 over its ground with nothing under it: rules_build_smoke's "No portal model floats over its ground" on main.

## Acceptance

- The Entranceway's model stands on its ground (a foot, or the land under it).
- The KNOWN FIX.648 line and its entry in the smoke's known list are gone.

## Validation

Godot smoke `rules_build_smoke` (tests/run_all.sh --out=DIR rules_build_smoke): the KNOWN FIX.648 line gone, then the check made hard again (drop its entry from the smoke's known list, or restore the `check`).

## Decisions and evidence

Red on main at least since f59d87233 (old map; storage/tmp/smokes-main-1125: "space:entranceway-home Entranceway 1.1"). Not listed on the new map's bake of s1125s (2026-11-25), so it may have moved; check again on the next bake before working on it. Cause not looked into. Made report-only on 2026-11-25 (the user: exact checks that block landings become warnings).

## Handoff / resume

Updated: 2026-12-03 (Europe)
Commit: fix/cave-mouths-wide
Implemented: nothing floats there any more: the red was the old map's (f59d87233); on the new map the Entranceway is a legend's home drawn
as a door only (MAPEDIT.272, layout_hand), and the bake's building fronts leave no floating front (tests/building_fronts_ratchet.json
`floating` {}). Its entry left the smoke's known list: the floating check is hard for it again.
Validation: rules_build_smoke 2026-12-02 on main (the reds triage run kept in storage) and on this branch (storage/caves/wide-lane4/rb1): "floating
with no foot 0", no KNOWN FIX.648 line.
Next action: none
Blockers / unverified: none
