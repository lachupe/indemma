---
id: "FIX.359"
kind: "fix"
status: "done"
priority: "P3"
area: "bake"
renamed_from: []
owner: "unassigned"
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

Updated: 2026-11-03
Commit: none
Implemented: none
Validation: none
Next action: make sea.py keep the three fields when it writes the mask
Blockers / unverified: none

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk close of the maybe-covered bugs: later work probably fixed it); not re-verified by picture. Triage evidence: bake/sea.py rewritten as bake/land/sea.py: stage writes sea_mask.bin with classes_sha256, no rerun file
