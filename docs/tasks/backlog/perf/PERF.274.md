---
id: "PERF.274"
kind: "perf"
status: "open"
priority: "P1"
area: "perf"
renamed_from: []
owner: "unassigned"
verification: {"measurement": "Reconcile owner totals to GPU counters and report peak including textures with Medium characters"}
topic_plan: "docs/plan/performance-track.md"
fast_check: "Count selected imported mesh surfaces, shadow and LOD payload once per resource"
deep_check: "Trace unique GPU buffer owners at preload, first view and through travel on the same Mobile build"
---

# PERF.274 — Attribute resident GPU buffers and measure the gap to 3 GiB with Medium character textures
## Goal and scope

User on 27 Dec. “Please check what eats those 1.3 GB of GPU buffers while the other session investigates textures. Let's aim for below 3 GB while keeping Medium character textures.”

Measure buffers separately from PERF.271 (texture ownership). Keep Medium characters, Low models, Mobile, shadows off and the same map for comparison. Preserve preloading under ADR 0469 and mesh.arrays (GpuReadback). No change to defaults or appearance.

## Acceptance

- Identify imported, generated and derived meshes, instance and other buffer allocations by unique resource. Report unknown bytes and avoid counting shared references twice.
- Compare total graphics usage against 3072 MiB throughout startup and travel, including texture costs. Do not equate imported payload with live savings or a driver budget.

## Validation

Compare imported surface metadata to held paths and mesh RIDs without GPU readback. Separate base, shadow, level indices and skin. Check repeated instances count geometry once, distinct copies separately. Reconcile renderer samples at preload, first view and travel on matched hardware. Check that no models load after Play.

## Decisions and evidence

27 Dec, build 049c22b380, Intel Mobile. See storage/topics/gpu-buffers-1227/report.md. The trace shows 910 MiB of buffers before view, 1293 at first view and 1378 by travel. The local import inventory found 702.58 MiB of selected mesh streams including 399.93 creatures and 212.76 props. Runtime ownership remains to verify. Keep Medium.

## Handoff / resume

Updated 2026-12-27 UTC. Analysis only. Next correlate retained meshes and instance allocation capacities with renderer deltas in a scheduled rendered measurement after the gate freeze. No new Godot run or bake.

## Dec 27 shadow and copy measurement

User asks how much sharing 336 copies and omitting shadows saves. Probe on 049c22b380 Mobile RTX 3060 Ti, Medium characters, paused after same tour. 337 calls, 251 live redundant copies. Shadow detach freed 81.03 MiB (343 of 2055 survived), then clearing copied surfaces with materials retained freed 16.69 MiB. Disposal estimate only. Two missing floor images and worker pool exit warning. See storage/topics/gpu-buffers-1227/report.md and arch.PbXyD5/render/godot.log. No shipping change.

## Shadow cost and profiles

27 Dec user deferred geometry sharing and requested shadow performance, Minimum and dynamic memory investigation. Three Mobile runs at 049c22b380. Laptop Medium, Minimum Medium and Minimum Low ended at 4771, 4765 and 4231 MiB. After shadow release 4690, 4684 and 4150 MiB. No detectable median GPU penalty in matched paused view, 81 MiB recovered. Forward+ depth pass differs. See storage/topics/gpu-buffers-1227/report.md. ADR 0469 remains in force. No shipping change.
