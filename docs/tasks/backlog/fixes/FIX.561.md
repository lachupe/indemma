---
id: "FIX.561"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-12-12"
---

# FIX.561 — A building model's footprint shows a flat plate where the model does not cover it (mansion 4771 yards)
## Goal and scope

Found 2026-11-19 in the after-bake capture of package m1119h (storage/m1119h/4771-play.png): the Dunadan mansion
(space:left-wing-of-a-dunadan-mansion, MAPEDIT.668) stands in a walled court whose two inner yards are a uniform flat
grey-green slab, visibly cut off from the terrain. The models session found the cause: the model has no plate; the slab
is LocalSpaceRoot.build_shell()'s "ShellGround" plate over the whole 3-cell footprint. Shrinking the plate to the model
shows water, because the baked land has a hole under a miniature's footprint.

A decision for the land track: either the bake cuts the land only where the model covers it (the rest of the footprint
keeps its own ground, cover and props), or the footprint is trimmed to the model. One rule for every model on a
footprint; then delete the full-footprint plate.

## Acceptance

- The mansion's yards show the land's own ground, joined to the terrain outside; no plate, no hole.
- No other footprint model shows water or a hole where its plate was.

## Handoff / resume

Updated: 2026-11-19
Commit: none
Next action: find where the bake cuts the land under a footprint; decide cut-to-model vs trim-footprint
Blockers / unverified: none

## Track C triage 2026-12-11

Judged maybe-covered by the Track C triage: later work (landed commits named in the survey, <storage>/tmp/survey/trackc/CLOSE-REPORT.md) probably fixed it, and only a picture or live look can show it. Moved to needs-verification for the verifier's pictures; rooms to shoot: 4771.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk close of the maybe-covered bugs: later work probably fixed it); not re-verified by picture. Triage evidence: FIX.893 slice 2 0acae4ae31 surround vs footprint plates; socket=levelled land memory; none direct
