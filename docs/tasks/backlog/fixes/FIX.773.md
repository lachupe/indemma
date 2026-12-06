---
id: "FIX.773"
kind: "fix"
status: "open"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
---

# FIX.773 — Gem dike invisible: one drawn hedge-and-dike body for gem rings and room sides
## Goal and scope

The user, 2026-12-01, of Bree's icon from the east (gem.bree, after-s1201l pictures): "Why doesn't east gate of bree have the dike
or this brush wall?". Then, on the round 12 pictures: "Better, but looks quite open still. Northern part too".

A gem's dike (`ditch`) is dug into the land (bake/socket_fit.py hold_beds(), ditch_part()): the outermost `width` units of the bed,
held `depth` under its level. The fine land grid has one point every 2 units (bake/grid.py FINE, 8 a 16-unit cell).
- Bree's ditch, 1.2 wide, holds 0 or 1 point across. It shows only as scattered bare-earth wedges at the bed's edge, never as a dike.
- Fornost's Old Castle ditch (gem.fornost-old-castle, 2.0 wide, north) is at the limit: one point across.
- GemSchema.ditch_fault() and socket_fit.ditch_fault() accept any width over 0.

Two systems draw one thing:
- Room sides: bake/side_bodies.py lay_hedge(), a hedgerow with "bank" and "ditch" pieces, which are mounds, not a cut.
- Gems: src/runtime/rooms/hedge_ring.gd HedgeRing, plus the land ditch.

Scope: one hedge-and-dike body shared by gem rings and room sides (refactor, not per case). The dike becomes a drawn body
outside the hedge: a continuous earth ditch with a grass lip, like BankMesh's chains (FIX.415), not a land cut finer than the
grid. Owned paths: bake/socket_fit.py, bake/socket_bed.py, bake/side_bodies.py, src/runtime/rooms/hedge_ring.gd,
src/runtime/world/bank_mesh.gd, src/runtime/world/gem_schema.gd.

## Acceptance

- Bree's dike reads as a continuous ditch outside its hedge on W, S and E, broken only where the two roads cross. The same
  for room sides whose words name a hedge on a dike.
- One body draws the hedge and the dike for a gem's ring and for a room side. The old path is deleted, not kept beside it.
- The schema (GemSchema and socket_fit ditch_fault()) refuses a land ditch under 4 units (2 fine steps), if the land form stays at all.
- No test of today's numbers: a rule test that every drawn dike is continuous along its run outside its gaps.

## Validation

tools/quick_gate.sh with gem_stand_smoke and the socket/side tests the change touches; after the package bake, a capture of
gem.bree (eyes from 117097 and 117063, an orbit) and the Fornost Old Castle.

## Decisions and evidence

- Findings: <storage>/cities-icons/bree-dike/FINDINGS.md (2026-12-01).
- The hedge half was the row's data. gem.bree's `enclosure.open` ["east", 2.0, 7.5] left only a stub south of the east
  opening. Fixed on fix/bree-hedge-600-1201 (round 12 of FIX.308), not here.
- P2: the towns hit are Bree (invisible) and Fornost (at the limit).

## Handoff / resume

Updated: 2026-12-01 (+01:00)
Commit: none
Implemented: none
Validation: none
Next action: design the shared body (where the dike's chain is laid: bake side piece or runtime mesh) and price it.
Blockers / unverified: whether the Fornost ditch shows at all (no capture yet).

Slice 1 (2026-12-01, branch fix/gem-ring-city-773): the gem's hedge is the town ring's. bake/city_ring.py lay_gems() lays a drawn gem's
course enclosure (Bree's hedge) with the side pass's hedge body (side_bodies.lay_hedge(): hedgerow, bank, ditch mounds) along the gem's
rectangle, `inset` in, gaps at its gates and `open` spans, under ring_key(carrier, n, gem) shown with the carrier room. HedgeRing, its
LowWallRun "hedge" piece and PalisadeRing.ringed_row() are deleted; architecture_smoke retired_ring_plank forbids them (allowlist 0).
Palisade gems (the Dunlending village, the small encampment) keep PalisadeRing.of_row(): their gate leaves hang from it (gate_frames()).
Step 2 (the dike cut, schema >= 4 units) waits for the pictures after this lands: the bank mound may already read as the dike.
