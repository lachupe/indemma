---
id: "FIX.1416"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Shaders track"
verification: {"scenario": "A Mobile start's log has no mip, framebuffer or pipeline error"}
topic_plan: "docs/plan/shader-track.md"
fast_check: "a SubViewport-size rule test"
deep_check: "one laptop Mobile start log"
implementers: ["6046e22c-8cfd-419c-b4c0-1a2dccc455f2", "Shaders track"]
stage: "in-progress"
branch: "fix/1416-mobile-mip-1222"
worktree: "mume3d-mobile-mip-1416"
assignment: {"session": "6046e22c-8cfd-419c-b4c0-1a2dccc455f2", "name": "Shaders track", "machine": "archalpha", "worktree": "mume3d-mobile-mip-1416", "branch": "fix/1416-mobile-mip-1222", "started": "2026-12-22T02:17:42Z"}
---

# FIX.1416 — Mobile: from frame 11 on, every frame asks mip 6 of a 6-mip buffer, and a framebuffer, a pipeline and a draw fail
## Goal and scope

Request: found 2026-12-22 by the Shaders track's reader of FIX.1415 in the laptop's Mobile cold start log
(<storage>/topics/aa706/laptop-mobile/run/godot.log, lines 40-70; meta.txt counts shader_errors 11117). Findings:
<storage>/topics/shaders-1221/fix1415-reading.md, F3. The user's standing goal for the track: "old hardware" and "wasted work".
Outcome: no render error in a Mobile start's log; no framebuffer, pipeline or draw created and failed every frame.
Evidence: from frame 11 on, every frame: get_texture_slice_view "Index p_mipmap = 6/7 is out of bounds (mipmaps = 6)" at
render_scene_buffers_rd.cpp:441, then framebuffer_create_multipass "All attachments unused", a null framebuffer,
"Mismatch fragment shader output mask (1) and framebuffer color output mask (0)", pipeline null, draw list inactive. It
starts long before LandBake (frame 11 against 11134). Guess: a mip-chain effect (glow or a blur) on a small viewport (6 mips:
32-63 pixels on its long side) that shares an environment with glow; candidates: the warm-up's own view, a figure or portrait
stage, the minimap.
Depends on: none.
Constraints: ADR 0478 (the warm-up's view); no look change without the user's look.

Fact and owner: find the viewport's owner with `tools/facts.py who`; glow is GraphicsSettings' (FeatureGroups).

## Acceptance

- A Mobile cold start's log on the laptop has none of these errors; the same start on Forward+ none either.
- The viewport that asked for it is named in the ticket, with why it had too few mips.

## Validation

Fast: a test that no SubViewport sharing an environment with glow is smaller than the glow's mip chain needs (rule, not today's
sizes). Deep: one Mobile start's log on the laptop, with the next laptop batch of the Shaders track.

## Decisions and evidence

- 2026-12-22, Shaders track: filed from the reader's F3; cause not read yet.
