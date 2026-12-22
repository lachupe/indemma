---
id: "FIX.359"
kind: "fix"
status: "done"
priority: "P3"
area: "bake"
renamed_from: []
owner: "unassigned"
closed: "2026-12-12"
---

# FIX.359 — The bake rewrites sea_mask.json without its _comment, format and made fields
## Goal and scope

bake/sea.py rewrites data/world/sea_mask.json without its `_comment`, `format` and `made` fields, so every bake shows churn in
that file.

## Acceptance

- A bake leaves sea_mask.json's `_comment`, `format` and `made` fields in place, so an unchanged sea gives an unchanged file.

## Validation

Two bakes in a row: sea_mask.json byte-identical.

## Decisions and evidence

Found by the ARCH.18 worker (arch/arch18-dir-layer 567e3591a), filed 2026-11-03 at its landing.

## Handoff / resume

Updated: 2026-12-12
Commit: none (no code change needed)
Implemented: nothing; the defect is gone on main eaff3f6610. bake/sea.py no longer exists: the mask is made by bake/land/sea.py
and written by tools/planes_faces_stage.py write_sea_mask(), which loads the existing sea_mask.json and updates only its own
fields, so other fields survive. sea_mask.json is a bake output in the world folder, no longer a committed file under data/world.
Validation: read of write_sea_mask() and `git show origin/main:data/world/sea_mask.json` (absent)
Next action: none (closed). Its classes_sha256 stamp belongs to FIX.936 (no input stamps on stored results).
Blockers / unverified: none

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk close of the maybe-covered bugs: later work probably fixed it); not re-verified by picture. Triage evidence: bake/sea.py rewritten as bake/land/sea.py: stage writes sea_mask.bin with classes_sha256, no rerun file
