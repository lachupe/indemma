---
id: "FIX.1282"
kind: "fix"
status: "open"
priority: "P0"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "Opaque palette shaders declare zero instance uniforms so cached rooms never overflow Godot's instance uniform buffer, while storey_rendering_smoke still clips lower-storey meshes"}
topic_plan: "self"
fast_check: "tests/storey_rendering_smoke.gd + tests/shell_open_smoke.gd"
deep_check: "quick_gate --landing"
implementers: ["agy-ca702afd"]
stage: "gate"
branch: "fix/1282-palette-instance-uniform-overflow-1219@9b020e7974be145018fb303084fc11c04e22b89c"
stage_note: "P0 main regression fix; quick_gate --landing PASS (6/6 Godot, 248 Python), handover_check OK (no bake needed)"
assignment: {"session": "agy-ca702afd", "machine": "archalpha", "started": "2026-12-19T10:02:17Z"}
---

# FIX.1282 — instance uniform cut_y in palette.gdshaderinc overflows Godot instance uniform buffer on cached rooms (FIX.1247 regression)
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- Common opaque palette shaders (`palette.gdshaderinc`, `palette_opaque.gdshaderinc`, `palette_both.gdshader`, `palette_cutout.gdshader`, `palette_canopy.gdshader`, `way_piece.gdshader`) declare zero `instance uniform`s so cached rooms across frames never overflow Godot's `global_shader_uniforms.instance_buffer_pos`.
- Lower-storey clipping (`FIX.1247`, `tests/storey_rendering_smoke.gd`) and mountain shell opening/closing (`tests/shell_open_smoke.gd`) continue to work via `material_override` (or a regular `uniform float cut_y` shader) applied only to actively clipped lower-storey meshes.

## Validation

- `tests/storey_rendering_smoke.gd`
- `tests/shell_open_smoke.gd`
- `tests/shader_compile_smoke.gd`
- `tools/quick_gate.sh --landing`

## Decisions and evidence

<Conclusions needed to continue; links to research/logs, not pasted transcripts.
Mark proposals and name who decided each change.>

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>
