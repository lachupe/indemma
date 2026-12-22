---
id: "FIX.272"
kind: "fix"
status: "done"
priority: "P2"
area: "ways"
legacy_id: "FIX.272"
owner: "unassigned"
closed: "2026-10-29"
---

# FIX.272 — Way pieces drawn untextured on the land (steps, boulders, stones of ways up and down)
## Goal and scope

The user, 2026-10-25, with a screenshot of the Misty Mountains (snow patches, cliffs) on the main build: "This exits down,
they lack some texture." The pieces of the ways up and down on the land (FEAT.103, round 2 in review for "stray stone
blocks") read as plain primitives beside the textured land: small pale cream steps down a cliff edge, tall grey blocks
stacked like a broken stair on a slope (the "boulders" look), small flat slabs beside the up/down arrows.

Cause: GroundWayBuilder and RoomWaysBuilder drew their vertex-coloured pieces with `RoomWaysBuilder.plain_material()`, a
flat StandardMaterial3D with no texture (path stones, laid treads, ladders, a way down's mouth), and the rock pieces (cut
treads, boulders, holds, a ledge) with `MapRoomView.face_material()`, the Nature Kit's flat "stone" on the palette shader:
no picture either, only the palette's faint procedural grain, while the land draws the ambientCG rock and gravel pictures.

Owned: `src/runtime/rooms/way_material.gd` (new), `src/runtime/world/shaders/way_piece.gdshader` (new), `src/runtime/rooms/ground_way_builder.gd`,
`src/runtime/rooms/room_ways_builder.gd`, `tests/ledge_rock_smoke.gd`. Linked: FEAT.103.

## Acceptance

- One material path for every piece a way builds: `WayMaterial` (`over()` a palette material, `plain()` for a
  vertex-coloured one) on `way_piece.gdshader`, the land's mountain pictures (rock_albedo_height, scree_albedo_height,
  mountain_normals) laid triplanar as light and dark about the palette colour; `plain_material()` is gone.
- Matched to where it stands: rock (the land's rock picture) in a natural room whose ground is rock (MOUNTAINS, HILLS,
  caves), gravel (its scree picture) in other natural ground, laid stone in a built place; timber (streaks) for ladders,
  ropes and their iron in a surface of their own (GroundWayBuilder "Timber", RoomWaysBuilder Mesher `timber`).
- In natural rock a path's stones and a ladder's slab are the face's rock (GroundWayBuilder.as_rock()), not pale slabs.
- Rule check, `tests/ledge_rock_smoke.gd` TEXTURED: every piece and look GroundWayBuilder.build() draws, natural and built,
  and a mouth, draws no mesh with an untextured or default material; the Mesher keeps timber apart; no way builder makes
  a flat StandardMaterial3D.
- Colour on the mean unchanged (the grain is about the palette colour), so the cave walls' match (FIX.47) holds.

## Validation

`./run.sh --headless --script tests/ledge_rock_smoke.gd` (95 checks); `tools/quick_gate.sh --jobs=2 ledge_rock_smoke
way_kit_smoke far_ways_smoke`. Off-screen captures, Forward+, before and after:
`storage/tmp/way-pieces/{before,after}/{misty-8264,misty-8256,broken-road-118258,redhorn-15189}.png`.
Not run: the map tier (stairs_smoke, ways_ends_smoke, way_looks_smoke, ways_on_ground_smoke: verifier's), Compatibility.

## Decisions and evidence

- Timber has no picture in the store; its grain is procedural (detail_noise streaks), no new asset.
- The Meshy stair models (laid_stair, way_model) keep their own textures; the cave kit's stone keeps the kit's.
- The town's stepped-box fallback (RoomTown.build_stepped_exit, no packs) is untouched.

## Handoff / resume

Updated: 2026-10-25 (Europe)
Commit: branch fix/way-pieces-material
Implemented: WayMaterial + way_piece.gdshader; both way builders through it; TEXTURED rule in ledge_rock_smoke.
Validation: see above.
Next action: the user's look at the captures; integrator lands.
Blockers / unverified: Compatibility renderer not captured; the map-tier way smokes not run here.
Proposed TODO / changelog text: FIX.272: the ways' steps, stones, boulders and ladders drawn in the land's rock, gravel
or timber grain (one WayMaterial path), not as flat untextured primitives.
Triage 2026-10-29 (plan-2026-10-29/TRIAGE.md §1): done; landed (TS-8 / bake gate records)
