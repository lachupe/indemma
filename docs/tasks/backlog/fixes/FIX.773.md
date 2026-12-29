---
id: "FIX.773"
kind: "fix"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
implementers: ["5ca783d7-c4f8-40ba-9cc1-e11b40cb304e", "920c6d17-8ad0-4929-8bcc-6df922eaad44", "924a2ef7-288c-4b2a-aabd-e1d52d820fe5", "Mapedit orphans", "Mapedits"]
user_word: {"quote": "If the ticket is old, before the cave reshaping or during it - close.", "day": "2026-12-29", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-29"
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
src/runtime/world/bank_mesh.gd, src/runtime/map/gem_schema.gd.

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

State 2026-12-17 (old-bugs batch 14, main c52e8a20d8): still open. Slice 1's one hedge body stands. Two dike systems remain:
side_bodies.lay_hedge()'s "bank"/"ditch" mounds (a raised lip drawn by BankMesh) and the gem row's land cut (gem.bree width 1.2,
gem.fornost-old-castle width 2.0; socket_fit.ditch_part()/hold_beds()), finer than the 2-unit land grid; ditch_spec.ditch_fault()
and GemSchema.ditch_fault() still take any width over 0. Fornost's castle ditch has no hedge, so deleting the land cut needs the
drawn dike there too. Pictures wanted of today's main before the slice: gem.bree from the east (eye 117097), the south (eye 117063)
and an orbit; Fornost Old Castle from the north. Then: one drawn dike body (a dip with a grass lip, in the hedge body and alone
for Fornost), the land-cut `ditch` path deleted, a rule test that every drawn dike runs continuous outside its gaps. Needs a bake.

## Map-edit package 2026-12-21

MAPEDIT.679, 104164 north, the Great Hedge: 13 thickets of a median height of 1.25, on a slope of 4.6. The words of 3410: "In places it looms as much as nine feet above the ground". Read: the solid hedge (`lay_hedge()` in `side_bodies.py`) is used only for a town's edge; any other hedge is a loose course of 1.5.
Acceptance: 104163, 104164 and 104165 north show one unbroken hedge, about nine feet over the trail's edge. FIX.375 has the general rule for low courses.

Capture lines: `mapedit679:104164:side:north`

## Hedges 2026-12-23 (Stabilize)

Five sides whose rooms name a hedge get a hand line on fix/1547-hand-sides-lay-1223 @ fc231f8afc: 116831 west, 5954 south, 5955 south, 98768 east, 98768 north. No general rule: it would change 12 sides, 2 against their words, 2 doubtful (storage topics/stabilize-1223/hedge-sides.md). Still open: 104163 north (a line re-chains 104164, 104165 and 3413, which lay the hedge today, so it needs a line that keeps its own course), 15742 south (re-chains a long run, fences become marsh pools), 118011 north (MAPEDIT.678 already names it).

## 2026-12-27

Released by the mapedit-orphans session: the room-hedge part (MAPEDIT.679) is on branch claude/mapedit-orphans-1227-abd506; the one drawn dike body of this ticket is not started.

## Closed as old 2026-12-29

Closed by the user's rule for faults reported before or during the cave reshaping (up to 26 Dec), not because a cure was proven. Not done: the drawn dike body, not started. A fault seen again becomes a new ticket.

## Closed by the user, 2026-12-29

> If the ticket is old, before the cave reshaping or during it - close.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
