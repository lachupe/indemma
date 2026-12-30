---
id: "FIX.575"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
track: "Performance track"
---

# FIX.575 — Rooms' floor shader (terrain_land) costs half the GPU frame on the Intel iGPU
Area: render / rooms' floor shader (`src/runtime/world/shaders/terrain_land.gdshader`, `terrain_body.gdshaderinc`)
Depends on: none

## Goal and scope

On the ThinkPad (Intel Arc ARL iGPU, Mobile, 1920x1200) the rooms' floor shader is about half of the GPU frame in
town, open land and first person. Off-screen views with it hidden (render_probe --hide=terrain_land.gdshader):
Bree 34 -> 13.4 ms, open land 30.1 -> 16.8, first-person town 30.0 -> 16.3, zoom 150 36.3 -> 26.8. Its body
(`terrain_body.gdshaderinc`, 2,163 lines) runs uniform-driven loops for every pixel (cells, rects, sides, octaves), so
every floor pays for every feature it might have. In Bree 217 nodes use it through 162 materials.

Make the floor cheaper for the GPU without changing its look.

## Acceptance

- On the laptop, the same views (render_probe --mode=igpu --size=window, warm caches) with the floor shown: its share
  (shown minus hidden) at most half of today's (Bree <= 10 ms, open land <= 7 ms), measured at a steady GPU clock.
- Pictures of a few floors (grass, road, town street, shallows edge) look the same before and after.
- No new pipeline storm: pipelines compiled while walking (long_frames_probe PLACE pipelines=) not above today's.

## Validation

render_probe as above, before/after on the same machine; arch pictures; tools/quick_gate.sh.

Named checks: tests/test_shader_inputs.py and shader_compile_smoke keep passing; the floor's cost is measured with render_probe as in Acceptance.

## Decisions and evidence

Evidence: sibling `storage/perf/laptop-7fps-2026-11-20.md` (raw runs in `storage/perf/laptop-7fps-2026-11-20/`), "Q2". Advised by Fable, 2026-11-20: first stub sections of terrain_body to find the dear loops; then a
few compiled variants (by what a floor really has) or per-room inputs moved to vertex data or a texture, watching the
pipeline count. Not FIX.572: the cover tables (texelFetch) are in the far land's shaders, not here.

## Handoff / resume

Updated: 2026-11-20 CET
Commit: none (filed from the laptop 7 fps investigation, branch perf/laptop-7fps)
Implemented: nothing
Validation: none yet
Next action: stub sections of terrain_body one at a time in an off-screen render_probe run and rank them
Blockers / unverified: a steady GPU clock needs the user (rps min=max, root), else compare at equal MHz

## Capture

Capture rooms: 117098, 2492
Look from the south at the floor, grass and road, before and after.
