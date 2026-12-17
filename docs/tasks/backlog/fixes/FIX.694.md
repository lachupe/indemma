---
id: "FIX.694"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
---

# FIX.694 — Paint: a full-size field room's plate centre and its rect may disagree (2219 at c 134,-89 painted only up to its centre row and column)
## Goal and scope

A full-size field room's painted plate may not agree with its published plate centre. Found while proving the fix for
package s1129d's release-verify red (mapedit/crack-valley-1128 @ c568b5de8, "a plate's centre points are its own floor however
thin"): on arch's kept pre-planes run `runs/20261129-063007-release-world` (06-write/world, 05-fine_field/surface_inputs.pkl),
room 2219, a full-size field room at cell (134,-89), failed the verify's paint-plate check ("the plates' centres painted as
their floors") under the OLD paint code: its painted blob ends exactly at its centre row and column, which suggests its plate
centre and its rect disagree (a half-cell offset, or a centre from the cell where the rect is shifted). The real s1129d bake did
not report 2219, so the planes stage probably moves it; with c568b5de8's centre_points() rule its centre points now read its
floor, which could leave only a 2x2 patch of floor if the mismatch is real. Owned paths: bake/surface_plates.py (plate centre,
plate rect), bake/surface_paint.py (paint_tile plate loop), and whichever stage writes the plate's centre vs its rect.

## Acceptance

- For every plate, its published centre lies inside its own rect, and the painted floor covers the rect (not only up to the
  centre row/column): one rule, checked map-wide (a verify line or a census), never a per-room fix.
- 2219 (and any other room the census finds) paints its whole floor on a real bake.

## Validation

Census over a real bake's surface.json + paint.bin: plates whose centre is outside their rect, or whose painted share falls off
before the rect's far edges. Unit test of the rule. Then the coordinator's bake.

Named checks: tests/test_plate_centre_paint.py asserts that every plate's centre lies inside its rect and its painted floor covers the rect, as a rule over all plates.

## Decisions and evidence

Laptop, 2026-11-29 (the coordinator asked to file it, no code tonight). Proof data: the laptop's storage/tmp/s1129d-paint-proof/
on the laptop (old-world/new-world from the kept run). Seen only on a pre-planes snapshot: first check whether the final world
shows it at all.

## Handoff / resume

Updated: 2026-11-29 CET
Commit: none
Implemented: nothing
Validation: none
Next action: run the census on the current shipped world; if 0, close as not reproducible after planes
Blockers / unverified: whether the planes stage moves 2219 into agreement

## Capture

Capture rooms: 2219
Capture views: far
Look from the south at the field room's painted floor.
