---
id: "FIX.869"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Release build"
---

# FIX.869 — Dead tangents after FIX.529: ensure_tangents in ~20 .glb.import files and the ARRAY_TANGENT carriers (imported_source, nature_kit, shader_warmup)
## Goal and scope

Fable's review of fix/lane1-small (2026-12-04, <storage>/coordinator/FABLE-lane1-small.md): since FIX.529 no shader reads
TANGENT (the normal map's frame comes from screen derivatives), so the tangents the imports and meshes still carry are
dead weight: `ensure_tangents` in about 20 .glb.import files, and the ARRAY_TANGENT carriers in
src/runtime/.../imported_source.gd, nature_kit.gd and shader_warmup.gd. Remove them, and forbid them back.

Fact and owner: "no mesh carries tangents": tests/test_tangent_free_shaders.py (FIX.529's ratchet) extended to the
imports and the mesh builders.

## Acceptance

- No .glb.import asks for tangents; no runtime mesh builder writes ARRAY_TANGENT; a test forbids both.
- Memory or import time measured before and after (a note, not a check).

## Validation

test_tangent_free_shaders, shader_compile_smoke; a reimport of the touched models (bake: check with the coordinator
whether the .import change needs a reimport in the store).

## Handoff / resume

Updated: 2026-12-04 CET
