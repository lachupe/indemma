---
id: "FEAT.102"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
legacy_id: "FEAT.102"
owner: "unassigned"
closed: "2026-11-02"
---

# FEAT.102 — Character textures setting: Low 1K, Medium 2K, High 4K for player-race bodies
## Goal and scope

The user, 2026-10-23: always download bodies at 4K and keep the master losslessly in `keep/` (never the store); a
graphics setting "Character textures": Low 1K, Medium 2K (the default), High 4K, for player-race bodies (the player,
other players, NPCs of playable races). Ordinary mobs stay at 1K whatever the setting; big or important mobs 2K at
most. The web (Compatibility) always 1K. Godot has no texture-quality switch or streaming, so install writes the sizes
and the loader picks one.

Owned paths: `src/runtime/render/model_textures.gd` (ModelTextures.resolve(), character_tier()), `src/runtime/render/graphics_settings.gd`
(`character_texture_tier`), `src/runtime/hud/graphics_dialog.gd` (the row), `data/character_texture_tiers.json`,
`tools/meshy/character_tiers.py`, `tools/character_tiers_probe.gd`, `assets/texture_variants/characters/` (store pack
`assets/texture_variants`). Docs: docs/current/assets-and-models.md, "Mobs and bodies".

## Acceptance

- Settings > Graphics > Character textures: Low (1024 px), Medium (2048 px, default), High (4096 px); applies at the
  next start (bodies are pooled; the note and the info line say so).
- A body in the tier index loads its tier's copy, capped by its class (player: High; big: Medium), falling to the next
  lower installed copy, the canonical 1K body for Low; a preview draws High; Compatibility always Low.
- A body under `players/` never drops to the 256 px Low of the Model textures row.
- The tiers differ from the canonical body only in their images (install checks every other buffer byte for byte); no
  tier larger than the master is written.

## Validation

`python3 -m unittest tests.test_character_tiers`; `tools/quick_gate.sh graphics_settings_smoke` on arch;
`./run.sh --headless --script tools/character_tiers_probe.gd` for the numbers. NO SLOT is incomplete, never a pass.

## Decisions and evidence

- The Model textures row (1024/256, every Meshy model) stays for props and mobs; Character textures is a separate row.
- Measured 2026-10-23 on arch, Orc_Warrior_Male_Tripo (one 4096 px colour map, 13,240 triangles, 61 bones; master
  keep/tripo/orc-warrior-male-p2/avatar_orc_fbx.glb, finished `--smooth --texture 4096`, byte-identical geometry to the
  installed 1024 finish):

  | Tier | Disk (GLB + extracted picture) | Video memory of the texture |
  |---|---|---|
  | Low 1024 (canonical, as installed today) | 0.95 MB | 3.00 MB (RGB8, no mipmaps; 4 MB as RGBA on most cards) |
  | Medium 2048 | 2.75 MB | 2.67 MB (DXT1, mipmaps) |
  | High 4096 | 10.20 MB | 10.67 MB (DXT1, mipmaps) |

  As the GLB extraction leaves them (lossless, no mipmaps) the 2K and 4K pictures took 12 and 48 MB; install now sets
  their import to VRAM-compressed with mipmaps. Every installed body's 1K picture is still lossless without mipmaps
  (3-4 MB each, would be 0.67 MB compressed): a separate decision.
- Masters (2026-10-23): only the orc has a 4K master. The 48 Meshy player bodies (keep/meshy/*-figures-*/rigged.glb),
  the Ranger and the elf/man finger trials are 2048 px: Medium can be built from them without credits; High needs new
  4K textures (a Meshy retexture or a new generation per body: credits, the user's yes first). Man_Warrior_Male_Fists
  is made from Man_Warrior_Male by close_fists.py.
- Medium built 2026-10-23 (the user: "Yes: build Medium (2K) tiers for the 48 Meshy player bodies"): all 49 `players/`
  bodies (Fists through close_fists.py on the 2K finish), geometry byte-identical, pictures RMSE 2.6-6.0 from the
  installed 1K ones (JPEG noise: no colour shift, no 32 px patch above 14; install's limit 8). Totals: disk +271 MB in
  the texture_variants pack (store 5d125394; 5.5 MB a body, GLB and its extracted picture), video 2.67 MB a body at
  Medium against 3.67 MB on average for today's uncompressed 1K. High for them still needs 4K textures (credits).

## Handoff / resume

Updated: 2026-10-23
Commit: branch character-texture-tiers
Implemented: the setting, the loader, the install tool and probe; the orc's Medium and High tiers and the 49 Meshy
player bodies' Medium tiers in the texture_variants pack (store 5d125394).
Validation: tests.test_character_tiers; quick gate (graphics_settings_smoke) passed on arch at cc8972a56.
Next action: none for 4K of today's bodies: the user, 2026-10-23, "I will anyways redo all player models. Or at least
some player models. With fingers." Each new body: keep the 4K master in keep/, finish it at 4096 with its flags, then
`character_tiers.py install --canonical --class player` writes its 1K body and both tiers (its old entry replaced).
Open: whether the 1K bodies import compressed.
Blockers / unverified: the orc's canonical body is on animation-lab (not main) until it lands; not seen on screen.
Proposed TODO / changelog text: FEAT.102, Character textures (Low 1K, Medium 2K, High 4K) for player-race bodies.
Triage 2026-10-29 (plan-2026-10-29/TRIAGE.md §1): needs-verification; landed (TS-8); the setting after FEAT.148

## Review 2026-11-02

The user's look (tools/verify_tickets.py review page): approve.
