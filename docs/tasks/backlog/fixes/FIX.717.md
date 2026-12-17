---
id: "FIX.717"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
---

# FIX.717 — Compatibility renderer: rocks, bushes and grass tufts on the land draw black, the land's rock and colour washed out
## Goal and scope

Found while proving FIX.317 (2026-11-30). With `--rendering-method gl_compatibility` the land shader compiles and the
land draws, but beside Forward+ and Mobile of the same view room 110 Trail in the Wilderness (the Lhun Valley) shows:

- rocks, bushes and grass tufts standing on the land as black shapes (black blobs along the hill's foot, black grass
  tufts in the field); Forward+ and Mobile draw them grey, green and yellow;
- cliff and hill faces striped, a few checkered white patches on slopes (the wide view);
- the whole land paler and greener-grey, the hill's rock and sand colour gone. Part of this is FEAT.154 S-c by design
  (no mountain or ground surface maps on Compatibility); what of it is wanted is to be decided against that.

The start log has no SHADER ERROR and no ERROR line, so it is a material or shader path that compiles but draws wrong on
GL Compatibility (likely a prop/foliage shader that reads something Compatibility lacks, or a lighting difference).

Compatibility is the web renderer and the fallback for weak GPUs (AGENTS.md).

## Acceptance

- On Compatibility, rocks, bushes and grass tufts on the land draw with their colour, not black, in room 110's play and
  wide views; no checkered white patches on slopes.
- The cause is removed at its source (the shader or material path), not per prop; Forward+ and Mobile unchanged.

## Validation

Off-screen captures of room 110 on the three renderers (as FIX.317's 2026-11-30 run) before and after; the start log's
shader_errors 0 on each.

Named checks: tests/test_shader_inputs.py and shader_compile_smoke keep passing; the Compatibility captures show no black props.

## Decisions and evidence

Pictures (main cd7275f72, desktop NVIDIA under Xvfb):
- Compatibility: <storage>/ticket-shots/FIX.317-1129/gl_compatibility/110-play.png, 110-wide.png
- Forward+: <storage>/ticket-shots/FIX.317-1129/fp2/110-play.png, 110-wide.png
- Mobile: <storage>/ticket-shots/FIX.317-1129/mobile2/110-play.png, 110-wide.png

## Handoff / resume

Updated: 2026-11-30 CET
Commit: none (filed only)
Implemented: nothing
Validation: none yet
Next action: find which material draws the black props on Compatibility (one off-screen Compatibility capture of room 110)
Blockers / unverified: whether the washed-out land colour is all FEAT.154 S-c

## Capture

Capture rooms: 110
Capture views: far
Look from the south at the rocks, bushes and grass tufts on the land, on the Compatibility renderer.
