---
id: "FEAT.288"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
closed: "2026-11-18"
---

# FEAT.288 — Land cover drawing: cover codec and the ground texture array (phases 0 and 2)
## Goal and scope

Linked: FEAT.196. Phases 0 and 2 of the land-cover drawing design (knowledge repo: proposals/land-cover-render-2026-11-15/DESIGN.md, linked FEAT.196).
Phase 0: `bake/cover_codecs.py` (cover.bin and paint.bin B route byte layouts; tables of 30 base kinds, 19 accents, states, road
surface and condition, floor material x people, 12 rock families) and `tools/gen_cover_codecs.py` writing
`src/runtime/map/cover_codecs.gd` and `src/shared/world/shaders/cover_codecs.gdshaderinc`. Phase 2: the ground Texture2DArray grown from
12 to 28 layers (`assets/ground/pack_ground.py`, README, provenance `ambientcg-cover-2026-11-15`). Not here: the bake stage (phase 1)
and the shader reader (phase 3).

## Acceptance

- `tests/test_cover_codecs.py` green: generated files current and equal to the Python tables, bytes round-trip, kinds fit fields.
- Layers 0-11 keep their places; 28 layers, 1K, two columns (2048 x 14336), about 78 MB VRAM for both arrays (ThinkPad budget; no web path).
- Provenance records every new set (CC0).

## Validation

tests.test_cover_codecs, quick_gate, handover_check. The array's headless import waits for a free test machine (a package was running).

## Decisions and evidence

Layer numbers are array indices (file order), not the design's palette numbers (the design's grass_short is array layer 1).
Texture picks by preview: tilled soil Ground048, cracked earth Rock029, granite Granite002A, layered Rock051, dark Rock035, flagstones
PavingStones128, cobbles PavingStones046, tiles Tiles038, marble Marble012, cave rock Rock060, straw ThatchedRoof001A.
Contact sheet: storage/tmp/cover-textures/contact.png. The coordinator said the web version is no priority: no Compatibility set.

## Handoff / resume

Updated: 2026-11-15
Commit: dirty on feat/cover-draw (see git log)
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: codec module, generator, tests, 28-layer pack, README, provenance.
Validation: test_cover_codecs OK; import of the array pending a free machine.
Next action: integrator pushes the ground store pack at landing; phase 1 bake stage and phase 3 shader reader next.
Blockers / unverified: shader GS_MEAN table has no means for layers 12-27 yet (phase 3); no bake change.
