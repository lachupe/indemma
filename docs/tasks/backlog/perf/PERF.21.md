---
id: "PERF.21"
kind: "perf"
status: "superseded"
priority: "P2"
area: "perf"
renamed_from: []
owner: "unassigned"
closed: "2026-12-06"
---

# PERF.21 — textures: every 3D texture compressed for the GPU, and their memory known
Depends on: PERF.1 (the load test tour)
## Goal and scope

Most textures are imported VRAM compressed (compress/mode=2: 3,096 .import files), 2,399 lossless (mode=0): mostly
item icons and UI (fine), but some 3D ones too: props/quaternius-pirate-kit (73), texture_variants/meshy (72),
props/meshy-rustic (72). Textures inside the .glb/.fbx models follow the model's import settings, not checked. On an
integrated GPU sharing main memory, an uncompressed texture costs memory and bandwidth. Compress every texture drawn in
3D, and report the textures' memory per tour view.

## Acceptance

- No uncompressed texture in a 3D material (a check that forbids it).
- The textures' memory per tour view in the results table.

## Validation

The load test tour (PERF.1) before and after, on the ThinkPad and on arch; the numbers in this ticket; quick gate.

## Decisions and evidence

Count of 2026-11-21 over assets/**/*.import.
Filed 2026-11-21 from what large engines do that the first PERF list missed.

## Handoff / resume

Updated: 2026-11-21
Commit: ticket only
Implemented: nothing yet
Validation: none
Next action: refine, then measure with the tour
Blockers / unverified: the tour (PERF.1)

Closed 2026-12-06 into PERF.47 (Fable's review of perf topic 2): its texture rule now covers every picture drawn in 3D
(extracted or uri-linked by a .glb/.gltf, or named by the 3D layers' code), with a check that forbids a new one; the
textures' memory per tour view moved to PERF.2.
