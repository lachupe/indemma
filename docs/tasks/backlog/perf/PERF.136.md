---
id: "PERF.136"
kind: "perf"
status: "parked"
priority: "P2"
area: "perf"
renamed_from: []
owner: "unassigned"
verification: {}
---

# PERF.136 — macOS releases ship Metal-baked shaders from a Mac CI step
## Goal and scope

Request: the user, 2026-12-17, on "shader baking is on for Linux and Windows (ADR 0269)": "Why no mac? Can we do it on github? Can we enable it for more?", then "We probably just need an additional mac build step with extra deliverable?"
Outcome: a release workflow step on a GitHub macOS runner exports with the shader baker under Metal for Forward+ and Mobile and produces `shaders-macos.pck`, the baked shader cache for the Mac. Step 1 (this branch): the CI job and the pack as a workflow artifact, run on demand (`macos_shaders` input), to prove Metal baking works on the runner. Step 2: build.sh and the packer ship it as a pack beside the macOS engine, with an ADR.
Excluded: Windows (D3D12) baking, run-time-made shaders (LandBake, TuftShader), the driver's pipeline compile.
Depends on: PERF.135 (Mobile baking on Linux and Windows).
Constraints: ADR 0269 (baker on release exports; Metal containers only from a Mac editor), ADR 0413, the baker never runs under --headless.

Fact and owner: release.baked_shaders, tools/release/packer.py:with_baked (step 2 joins the Mac pack there).

## Acceptance

- A `macos_shaders` workflow run on macos-15 uploads `shaders-macos.pck` holding SceneForwardClusteredShaderRD and SceneForwardMobileShaderRD entries in Metal form.
- Step 2: a Mac release starts with those shaders found in the cache (no scene shader compile for baked materials in the start log).

## Validation

Step 1: one workflow run and its log (file counts by kind printed by shader_pack.py). Step 2: a cold start on the Mac runner with and without the pack.

## Decisions and evidence

- 2026-12-17, the user, after the first run: "Ok, park it. May be I will get someone else with a better mac to run this for me. Not now." Parked; the job and scripts stay on branch perf/macos-shaders-1217 (1a5b48f250), unlanded.

- 2026-12-17, run 50046177000 (macos-15): Metal works on the runner ("Metal 3.2 - Forward+ - Using Device #0: Apple - Apple Paravirtual device (Apple5)"). The Forward+ export exited 0 but took 4389 s; Metal failed to compile some SceneForwardClusteredShaderRD variants: "'sampler' attribute parameter is out of bounds: must be between 0 and 15" (Metal's 16-sampler limit without argument buffers; the paravirtual Apple5 device may lack the argument buffers real Apple-silicon Macs use, so the runner may bake a different form than a real Mac reads). The Mobile export ran 30 min more and was cancelled at 14:14 UTC; no pack was made.
- 2026-12-17: baking saved about 8 s of 72 s cold warm-up on arch Forward+ (PERF.39); Metal's own compile step may make the saving larger; unmeasured.

## Handoff / resume

Updated: 2026-12-17
Commit: perf/macos-shaders-1217 (unlanded, parked)
Implemented: export preset "macOS shaders", tools/release/macapp/bake_shaders.sh and shader_pack.py, release.yml job macos-shaders.
Validation: run 50046177000: Metal device found, Forward+ baked in 73 min with sampler-limit errors, Mobile cancelled after 30 min.
Next action: none until the user brings a real Mac; then run tools/release/macapp/bake_shaders.sh there and check the sampler errors and whether the Mac reads the pack.
Blockers / unverified: a real Mac's argument-buffer mode versus the runner's; about 2.5 h of Mac runner time per bake.
