---
id: "PERF.47"
kind: "perf"
status: "open"
priority: "P2"
area: "perf"
renamed_from: []
owner: "unassigned"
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

## Handoff / resume

Updated: 2026-12-01 CET
Commit: none
Implemented: the ticket
Validation: none
Next action: the laptop session takes it (channel), branch, gate, PLEASE LAND to the Coordinator
Blockers / unverified: why the rustic textures escaped FEAT.148's rule
