---
id: "FIX.224"
kind: "fix"
status: "needs-verification"
priority: "P2"
area: "fix"
legacy_id: "FIX.224"
owner: "unassigned"
stage: "shots"
stage_note: "landed on main: 01b2a4cef (2026-10-16) names it; nothing reopened it (ticket cleanup 2026-12-01)"
---

# FIX.224 — Tangent warnings at every start: the shader warm-up drew normal-mapped materials on a bare triangle
## Goal and scope

The user (2026-10-16, Forward Mobile on Intel ARL; also seen in Forward+ starts) gets bursts of
`WARNING: Attempting to use a shader  that requires tangents with a mesh  that doesn't contain tangents`
(`render_forward_mobile.cpp:2988`). FIX.118 noted three of them with the warm-up on. Stop them at the source and
guard it. Owned paths: `src/runtime/render/shader_warmup.gd`, `tests/tangents_smoke.gd`, `tests/tiers.txt`.

## Acceptance

- No surface the world draws at the start, at the Dwarven Halls of the Blue Mountains (86 outside, 77 inside) and at
  Mithnaur's Vast Cavern (8148, 8150) asks for tangents its mesh lacks (headless tree walk).
- The warm-up's set (shipped kinds and their twins) draws no tangent-needing material on a format without tangents.
- In the game: no tangent warning in `user://logs/godot.log` after a start (Mobile and Forward+).

## Validation

`./run.sh --headless --script tests/tangents_smoke.gd -- --map=/home/db/mume/adra.xml` (map tier; the made-up and
warm-up checks run without a map too). Gate: `tools/quick_gate.sh tangents_smoke shader_warmup_smoke`.

## Decisions and evidence

- Godot (4.7 source, `servers/rendering/rendering_server.cpp`, "We must use tangents if using normals") gives every
  surface with normals the tangent bit. So only a surface built without normals can trigger the warning; the warning
  fires when the material's shader `uses_tangent` (NORMAL_MAP, BENT_NORMAL_MAP, TANGENT, BINORMAL, ANISOTROPY) and
  does not write TANGENT/BINORMAL (`render_forward_mobile.cpp`). For BaseMaterial3D: normal map, bent normal map,
  detail (it mixes NORMAL_MAP), anisotropy, height map; triplanar writes its own tangents.
- The user's logs of 2026-10-16 (`godot.log`, `godot2026-10-16T11.11.42.log`, `…T11.48.08.log`): 6-7 warnings
  each, all at the start, during the warm-up before the map is built; none later in play.
- Cause: `ShaderWarmup.twins()` draws each material met on no piece (`ANY_FORMAT`: kept tinted copies of model
  materials, which carry normal maps) on the three commonest plain formats. With the user's record merged in, the
  third commonest is `1` (vertex only: no normals, so no tangents): one warning per normal-mapped material.
- The world itself: the headless walk looks at 1283-6543 surfaces per place and finds none drawn in a
  normal-mapped material offline at all (normal maps arrive with live mobs/models, which carry normals). The seven
  Quaternius weapons import with `ensure_tangents=false` but have normals, so they get tangents all the same.
- Fix: such a material goes only on the commonest plain formats that carry tangents
  (`ShaderWarmup.id_needs_tangents()`, `needs_tangents()`, `TANGENT_FEATURES`). Script-only: no shader changed.

## Handoff / resume

Updated: 2026-10-16 Europe/Berlin
Commit: 01b2a4cef on `claude/fix-tangents` (gate log /tmp/indemma-gate-1232185, PASSED)
Implemented: the warm-up's placement rule and `tests/tangents_smoke.gd` (tree walk over the start and four places,
the finder on made-up meshes, the warm-up's twins on a made-up set and the shipped list).
Validation: tangents_smoke ok with the map (22 checks); quick gate tangents_smoke + shader_warmup_smoke, 5 of 5 tests
and 5 Python modules passed (the first run failed only for the then-untracked .uid).
Next action: the user's next start shows no tangent warning in `user://logs/godot.log`.
Blockers / unverified: no rendering run (headless never prints the warning); live play (mobs, weapons) not walked.
Proposed TODO / changelog text: FIX.224: the tangent warnings at every start are gone. The shader warm-up drew
materials it met on no piece (tinted copies of models' normal-mapped materials) on a bare vertex-only triangle among
the commonest formats; such a material now goes only on formats with tangents. A new smoke walks the world at the
start, the Dwarven Halls and Mithnaur's cavern, and the warm-up's set, for any surface asking for tangents it lacks.
