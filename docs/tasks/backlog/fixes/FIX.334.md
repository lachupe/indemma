---
id: "FIX.334"
kind: "fix"
status: "needs-verification"
priority: "P2"
area: "ground/props"
renamed_from: []
owner: "unassigned"
landed: "c64ccb2d4e5f 2026-12-04"
stage: "shots"
prove_by: "terrain_smoke"
stage_note: "landed 2026-12-04; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply"
---

# FIX.334 — terrain_smoke: a prop tree stands 0.27 sunk since release 2026-11-01a
## Goal and scope

terrain_smoke fails on main: a prop tree stands 0.27 sunk. It broke at the release bake bba8c0b36 (2026-11-01a: landform
fixes and FEAT.126 props through stage 4b), by mume-95's bisect, 2026-11-01.

## Acceptance

- No prop stands sunk on the shipped land: fix where props take their height, for every prop, not this one tree.

## Validation

terrain_smoke on main's map tier.

## Decisions and evidence

Bisect by mume-95 on arch, 2026-11-01 (reported to mume-7f); filed by mume-7f.

## Handoff / resume

Updated: 2026-11-01
Commit: none
Implemented: nothing yet
Validation: none
Next action: reproduce on main's map tier, then fix at the source
Blockers / unverified: none

## Rerun 2026-12-04 (UI Fixes, wide2)

tests/terrain_smoke.gd on main 570a0b780 (bake1204's world, one run through godot_slot): 488 checks, the prop footing check ("Prop %s is
not sunk under the lowest ground of its footprint") holds for every prop; the smoke's one red is another check (R2c: the surface mask at 2
texels a cell has 1 wrong cell of 20355), not this ticket's. The sunk tree is gone since the bakes after 2026-11-01. Closed on the smoke.
