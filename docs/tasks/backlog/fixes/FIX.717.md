---
id: "FIX.717"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "927ad807-151c-5fc8-8bcf-b5815dc2ebac"
implementers: ["927ad807-151c-5fc8-8bcf-b5815dc2ebac", "Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "fixer-717"]
stage: "in-progress"
branch: "land/release-060"
worktree: "indemma-landing"
assignment: {"session": "927ad807-151c-5fc8-8bcf-b5815dc2ebac", "name": "927ad807-151c-5fc8-8bcf-b5815dc2ebac", "machine": "archalpha", "worktree": "indemma-landing", "branch": "land/release-060", "started": "2026-12-30T06:47:44Z"}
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
## State 2026-12-17 (old-bugs batch 12): the likely cause removed by FIX.1110; a picture of today's main wanted

- FIX.1110 (done, 2026-12-12): cover_clutter.gdshader, the shader of the land's clumps (grass tufts, bushes, stones;
  src/runtime/world/cover_clutter.gd), converted its vertex colour from sRGB to linear always, which darkens it twice on
  Compatibility (OUTPUT_IS_SRGB): a tuft's colour of about 0.3 drew at about 0.07, black. It now calls
  colour_space.gdshaderinc to_output(), which converts only where the output is linear; cave_formation the same.
  tests/test_shader_colour_space.py forbids a hand-written gamma curve outside colour_space.gdshaderinc, so the class is
  closed at its source and Forward+ and Mobile are unchanged by construction.
- The land itself changed since the 2026-11-30 pictures: the full land shader is gone (2026-12-10, the land placed from the
  levels). The paler land on Compatibility is partly FEAT.154 S-c by design (no mountain or ground packs on Compatibility)
  and ADR 0031 (Compatibility is a fallback, not a target).
- Open: no Compatibility picture since FIX.1110, and the checkered white patches on slopes have no named cause.
- Picture wanted (today's main, off-screen under Xvfb as FIX.317's run): room 110 Trail in the Wilderness, play and wide
  views, noon, on gl_compatibility beside forward_plus, with each start log's shader_errors. Judge: tufts, bushes and rocks
  drawn in their colour, not black; any checkered white patch on the slopes.

## Independent review 2026-12-30 · 6d70368693b6 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-30
- sha: 6d70368693b6
- verdict: land
- check: test_shader_colour_space.py
- source: storage/topics/bugfixing-1224b/review-independent-176.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Decisions and evidence

30 Dec: grass blades cured on the Compatibility renderer, landed with fix/bugfixing-nobake-1230c. Left: a picture of room 110 on Compatibility, the checkered patches on slopes have no cause yet.
