---
id: "FIX.415"
kind: "fix"
status: "done"
priority: "P1"
area: "geometry/sides"
renamed_from: []
owner: "unassigned"
closed: "2026-11-09"
---

# FIX.415 — The bake's bank side piece reads as loose orange boulders on grass; draw it as one low grassy earth bank
## Goal and scope

The bake's `bank` side piece (bake/side_pieces.py: a chain of StandIns "mound" pieces, colour 0x6b5a45, drawn by
src/runtime/world/side_draw.gd) reads in game as loose orange boulders lying on the grass, e.g. 112789 west
(storage/p22-s4/b1/pairs/hill-bank-orbit.png). FEAT.67 S4b adds about 300 more. A bank should read as one low earth bank:
a grassy, soil-coloured mound with a soft, wandering profile and no straight lines, from a procedural mesh or the ground's
own texture (no Meshy without the user's word).

## Acceptance

- A side's bank pieces draw as one continuous low mound along the side (no separate lumps), grass on top, soil on its face.
- Profile and outline wander (noise), with no straight edges; it sits on the ground with no floating ends or sunk middle.
- One drawer for banks (no second system beside the mound stand-ins); a rule test on a synthetic side.

## Validation

The side-draw smokes; quick_gate; an off-screen before/after of 112789 west.

## Decisions and evidence

Asked by the coordinator 2026-11-09 from P2.2's S4 B1 pictures. Kept out of feat/67-s4's files.

## Handoff / resume

Landed on main 08c5da451 + dfdbf23f9 (checked 2026-11-09 by git log --grep; records pass). A test guards it, so done.

Updated: 2026-11-09 CET
Commit: branch fix/earth-bank (SHA in the hand-over report)
Implemented: src/runtime/world/bank_mesh.gd (BankMesh.build): the tile's "mound" pieces (and its neighbours' within 5 units) become one height-field
mesh on a 0.5-unit lattice shared across tiles: each piece a soft cap, each piece joined to its two nearest by a capsule (a gap in the chain is bridged up
to 6.5 units), soft maximum, value noise in outline and crest, height held to 1.3, sunk 0.35 into the pieces' ground with a skirt the land hides; grass top,
soil on steep faces and the foot (vertex colours, SideDraw.material()). SideDraw.build_banks() draws it as "Side_bank"; poses_of() skips mound pieces and
mesh_of("mound") is null (the key stays in KIND_OF only because tests/side_draw_smoke.gd, P2.2's file, demands a stand-in per mesh name). tests/earth_bank_smoke.gd.
Pictures: storage/fix415-bank/{before,after}/ (98298 and 114055: 112789's west side is a hedge on main; the bank there exists only in feat/67-s4's bake).
Validation: earth_bank_smoke, side_draw_smoke, side_plan_smoke; quick_gate and handover_check in the report. No bake needed (client only).
Second pass (look + colour): the pieces' cap is a smooth hump ((1-t^2)^2 of the distance from the chain's line, no flat top), reach capped at 1.25 units (about 2.5 across), height 0.4-0.7, sunk only 0.1 so the foot meets the ground; colour by the piece's own tint (BankMesh.earthiness: nearness to the soil colour 0x6b5a45): earth = the terrain's grass on top and at the foot (fades into the ground, no brown rim), soil only on the steep face; sand (dune 0xc8b88a) stays sand, no grass. Pictures: storage/fix415-bank/after2/. Test: a narrow-ridge, no-plateau, earth-has-grass and sand-has-no-grass case.
Third pass (2026-11-09, branch fix/bank-runs-cave-fade): a bank is a ridge along its own side. BankMesh.build takes each piece's edge id (SideDraw.build_banks reads it from the record): a piece links only to the nearest piece of its own side and the nearest one lying the other way along the run (never beside it, never another side's); overlapping caps combine by maximum, not a sixth-power sum, so no bank is wider or taller than one piece. Tests: earth_bank_smoke check_runs (parallel runs 3 apart stay two ridges, a corner's inside stays empty, overlapping runs no taller than one). Pictures: storage/fix415b/{before,after}/ (105509 ruin has banks on main; 98298). Also: walls faded for the camera drew every layer at 24% (palette_fade.gdshader now depth_prepass_alpha; tests/wall_fade_same_smoke.gd), pictures storage/fix-cave-fade/. Cave 99388's walls do fade (probe: sides 1-3 faded, palette ShaderMaterial); they read solid there mostly from low contrast over the dark void.
Next action: coordinator lands; after P2.2 merges, re-capture 112789 west; tune grass colour against the terrain if wanted.
Blockers / unverified: the ground is estimated from the pieces' z (no terrain sample), so across a slope a soil rim shows on the downhill side; gaps
wider than 6.5 units (openings) stay gaps. Cost: GDScript field of ~(r/0.5)^2 vertices a piece, not timed under load.
Changelog proposal: Changelog: A bank side piece is now one low grassy earth bank with soil on its face, wandering in height and outline, instead of a chain of loose orange boulders.
