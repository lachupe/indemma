---
id: "PERF.39"
kind: "perf"
status: "open"
priority: "P2"
area: "perf"
renamed_from: []
owner: "unassigned"
---

# PERF.39 — Shader baker trial: export with baked shaders, measure the cold-start stalls left
Depends on: PERF.18 (the warm-up's gaps)
## Goal and scope

Godot 4.5+ can bake shaders at export (export option, Forward+ and Mobile only), so a first start compiles no shader
source for the shaders the export contains: the `.gdshader` files and the materials of imported kits. Measured on arch
on 2026-11-27 (docs/perf/godot-features-study-2026-11-27.md, section 3): with empty caches the walk from 1578 into Bree
has one 27.2 s frame (`kit.load`, the main thread blocked while a kit's materials compiled) with the warm-up off, and
9.7 s with the warm-up on (default), after a 115.8 s warm-up; with warm caches the worst frame is 1.0 s. This ticket
measures how much of that the baker removes, before anything else is built on it.

Owned paths: `export_presets.cfg` (the Linux probe preset only), `tools/export_bench.sh`.

## Acceptance

- The Linux probe preset exports with the shader baker on.
- `tools/long_frames_probe.gd` walks (cold caches, warm-up off and on) run against the export on arch and the laptop,
  with the same arguments as the study; the table of worst frame, `kit.load` time and warm-up seconds, baked against
  not baked, is written into this ticket.
- A recommendation: keep the baker for releases or not; and whether the code-made material kinds (MaterialLibrary
  feature combinations, see-through and faded twins) should be written out as resources at export so the baker finds them.
- Web/Compatibility unchanged (the baker does not apply there).

## Validation

The probe runs named above, off screen (`tools/headless_gpu_run.sh --display=xvfb` on arch; Mobile on the laptop's
iGPU, short runs only); `tools/quick_gate.sh`. NO SLOT is incomplete, never a pass.

## Decisions and evidence

Study: docs/perf/godot-features-study-2026-11-27.md section 3; raw logs `storage/gf5/lf_*` on arch.
The baker does not remove the driver's pipeline builds; ubershaders and the pipeline cache cover those.
It helps only exported builds, not `run.sh` runs.

### 2026-12-04: slice of PERF.50 (blocked frame time under 15 ms)

Part of PERF.50 (one frame budget, a long-frame breaker, a ratchet); the C++ client engine is on hold, so this is the route. Priority raised to P1. Follows its parent in PERF.50's order.
The user, 2026-12-04 ~19:50: "About the C++ engine, lets no push this right now. Points: * transcript stays an issue * keybinds are ugly * networking is in c++ already, client directly should not have any issues, i guess? * engine in C++ will requre a rewrite in case we manage to go web, right? webassembly wont work, right? So, we got to focus on frame time, async processing and similar things. Frame time may be high, but blocked frame time must be below 15ms or so. If we will not manage to get that - then we need C++ engine etc. Write everything down in tickets (update PERF tickets), align with laptop and second agent on arch. Push for stabilization, but we shall place this topic higher on priority list." Earlier: "Player keypresses MUST be processed instantly."
