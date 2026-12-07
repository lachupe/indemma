---
id: "PERF.47"
kind: "perf"
status: "needs-verification"
priority: "P2"
area: "perf"
renamed_from: []
owner: "unassigned"
landed: "76c42b8ace26 2026-12-06"
stage: "shots"
prove_by: "test_texture_imports.py"
stage_note: "landed 2026-12-06; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply"
---

# PERF.47 — Texture compression: GPU-compress the 144 lossless Meshy rustic prop textures; BC7 for detailed colour-and-alpha textures; the install skills know the rule
## Goal and scope

The user, 2026-12-01, on the texture review (Release session): "Add one tickets for that - to resolve textures
compression. Make sure the asset install skill is aware of texture handling." The two points the user quoted:

1. 144 Meshy prop textures are stored lossless (`compress/mode=0`): `assets/props/meshy-rustic` (72) and its low-detail
   copies `assets/texture_variants/meshy/low/props/meshy-rustic` (72). They are model textures, not UI; lossless they
   take about 4x the video memory and disk of a GPU-compressed copy. Unless a reason is found (record it if so), they
   become VRAM-compressed with mipmaps, as FEAT.148's rule says for every picture a `.glb` names
   (`tests/test_texture_imports.py`, `ModelTextures` / `texture_imports`). Find why the rule did not catch them
   (folder not scanned, external textures not named by a `.glb`, an exception list) and close that gap in the rule,
   not per file (refactor, not per-case fixes).
2. BC7 (Godot: BPTC, "high quality" VRAM compression) instead of BC3/S3TC for detailed colour-and-alpha textures: same
   size, better quality; a look improvement, not a space saving. Decide which textures qualify (alpha in use and high
   detail: e.g. foliage cards, banners, murals' alpha parts), make it a rule in the same place, and re-import them.
   Today 2 of 3,507 VRAM textures are BPTC.
3. The install skills know the rule: indemma-place-assets (installing a model), indemma-import-meshy-kit,
   indemma-tripo-bodies, indemma-fix-models and indemma-manage-assets name the texture import rule (VRAM-compressed with
   mipmaps, normal maps as normal maps, BC7 where the rule says, lossless only for UI/2D art and its listed folders),
   and the one check that enforces it, so a new model cannot come in lossless.

Measured 2026-12-01 on arch (import cache of the main checkout): VRAM-compressed 3,505 files / 2,776 MB (.s3tc 3,503,
.bptc 2); other 2,389 files / 229 MB. Lossless folders by count: ui/socials/_default 130, items/icons 107, murals 80,
ui/generated/v1/spells 73, texture_variants/meshy/low/props/meshy-rustic 72, props/meshy-rustic 72, zones/areas 43,
ui/generated/v1/skills 35. UI, icons, murals and zone paintings stay lossless unless the user says otherwise.
No ETC2/ASTC (desktop only; adding them would double the textures).

## Acceptance

- No model texture is lossless outside a listed, reasoned exception; the import rule test fails on a new one.
- The BC7 rule exists, names its textures, and they are imported BPTC.
- The five skills above state the texture rule and its check.
- Release size: the props and texture_variants packs' bytes before and after, stated.

## Validation

tests/test_texture_imports.py (extended), quick gate; a re-import (tools/godot_slot.sh, one at a time); off-screen
pictures of a few rustic props and BC7 textures before and after for the user's look (captures only when the
machine's CAPTURES allows; never in parallel). Store push of the re-imported packs by the coordinator.

## Decisions and evidence

- The user, 2026-12-01: "Add one tickets for that - to resolve textures compression. Make sure the asset install
  skill is aware of texture handling." and "Send this ticket to laptop to handle right now".
- FEAT.148 (PERF M1): model textures VRAM-compressed with mipmaps; Full-quality textures option.
- Compression discussion 2026-12-01 (Release session): zstd on top of the GPU formats for downloads (FEAT.424
  slice 4); measured .ctex 37% with zstd -19, .scn 82%.

- 2026-12-06 (release train): the 144 rustic textures were already VRAM-compressed by fc294ded50 (orphan pictures) and
  the BC7 rule by 565f09ef31 (both 2026-12-01); the ticket was never closed. The gap left: the rule read only pictures
  extracted beside a .glb. Pictures a .gltf links by uri (megakit rocks and foliage, the pirate kit's ship atlases),
  and pictures the 3D layers' code loads by res:// path (floors, the mountain's maps, weather sprites, the emaceart
  atlas) stayed lossless: 21 of them, 64.5 MB of RGBA8 video memory. Now `tools/texture_imports.py` reads .gltf too,
  follows image uris, and scans the code of DRAWN_IN_3D (src/runtime rooms, render, world, ground, bodies, features;
  src/shared) for `res://assets/...` pictures; a templated path (murals, icons, zone paintings) is not followed, so
  those stay lossless as the user's 2D art. A code-named data map (height in alpha, normals the shaders read raw with
  hint_default_white) imports BC7 like the ground's and the cave stones' already did, never as an engine normal map
  (that keeps two channels). Texture arrays (2d_array_texture importer) are left to their importer. Lossless
  exceptions are KEPT_LOSSLESS, each with its reason: the kits' palette colormaps (flat colour cells that mipmaps and
  4x4 blocks bleed into each other, 1 MB each) and the 32x32 pirate palette atlases. The foliage BC7 pattern skipped
  `Leaves_NormalTree_C.png` for the word "normal" in its name: the skip is now bark only, and a real normal map is
  known from its model's material.
- Measured after the re-import (arch, 2026-12-06): the 21 pictures' imported files 35.9 MB (9 BPTC, 12 S3TC, with
  mipmaps) against 64.5 MB of RGBA8 before: 28.6 MB less video memory (44 %). `Atlas_Pirate.png` (1024x1024) is named
  by no model and no code: never loaded, only pack bytes (PERF.25's unused-asset removal).
- PERF.21 (every 3D texture compressed) is closed into this one (Fable's review of perf topic 2, 2026-12-06); its
  per-view texture memory line moved to PERF.2.

## Handoff / resume

Updated: 2026-12-06 CET
Commit: branch perf/47-texture-compression
Implemented: the rule covers every picture drawn in 3D; 21 .import files rewritten and re-imported; the five install
skills name the wider rule; tests for .gltf uris, code-named pictures, texture arrays and the reasons of the exceptions
Validation: tests/test_texture_imports.py (15 pass, the shipped-assets check included); texture_imports.py check: 0
Next action: none (the coordinator pushes the changed .import files' packs to the store with the landing)
Blockers / unverified: no before/after pictures (screenshots go to the laptop; the formats are those the ground and
props already draw with)
