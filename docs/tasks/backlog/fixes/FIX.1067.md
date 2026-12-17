---
id: "FIX.1067"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "933a35e5768d 2026-12-11"
stage: "shots"
stage_note: "landed 2026-12-11; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply"
---

# FIX.1067 — Holes' lids lost their place's stated roof (cut 14): Rivendell's white tile on the Bruinen path
## Goal and scope

A closed building on a vacated cell (a hole of its frame: MapWindow and a space's root) has a lid elven where an elven
room flanks it and in the roof its place states (Rivendell's `elven_roof` white tile). Since 200ac41a6e (Rip out, cut 14,
2026-12-05) the lid reads the stated roof and `culture_around` only from baked roof facts, which the bake wrote for
buildings alone: a hole's lid got none and drew grey elven slate. Seen on the real map at the two holes of the path over
the Bruinen, (383,-7,0) flanked by 104152 and (387,-7,0) flanked by 104156 and 113458: Rivendell's white tile lost.

Fact and owner: new: frame.vacated_lid, owner tools/found_gd/rooms/map_buildings.gd:hole_records (layout buildings.holes); one
runtime builder, src/runtime/world/vacated_mass.gd (the copies in map_window.gd and local_space_root.gd deleted).

## Acceptance

- Every hole of every frame has a baked record: its flanking rooms and its roof facts (MapBuildings.roof_facts over them).
- MapWindow and LocalSpaceRoot build a hole's mass through VacatedMass.build alone, passing those facts.
- tests/elven_roof_smoke.gd: a hole flanked by an elven room of a tiled place is elven in white tile, the full check.
- After the bake: the two Bruinen-path holes draw Rivendell's white tile.

## Validation

tests/elven_roof_smoke.gd alone; tests.test_baked_layout_pieces and tests.test_fact_owners; the coordinator's gate and
the package bake (bake input: tools/found_gd/rooms/map_buildings.gd, bake/baked_layout.py, src/shared/map/space_claims_read.gd).

## Decisions and evidence

- Found while fixing the red elven_roof_smoke (findings: elven-roof-red.md under the storage folder, tmp/hunt).
- Flanking rooms are now the bake's, by `taken_by` of the cell beside in the frame (the window's way); a space's root
  used `rooms_at` before. Until the bake, a hole's record is empty: its walls lose the flank's tint and its lid its place.

## Handoff / resume

Updated: 2026-12-11 CET
Commit: branch fix/elven-roof-red
Implemented: bake hole records, one VacatedMass builder, the test's full hole check
Validation: elven_roof_smoke alone, see the finishing commit
Next action: land with the pkg26 bake; look at the Bruinen-path holes after it
Blockers / unverified: the real-map look waits for the bake

## Closed 2026-12-11

Closed on the user's order of 2026-12-11: a landed commit carries the Fixes: trailer (933a35e576 2026-12-11 FIX.1067: the bake gives every hole its roof facts; one builder for va); not re-verified by picture.
