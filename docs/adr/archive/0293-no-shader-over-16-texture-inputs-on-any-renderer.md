# 0293 — No shader over 16 texture inputs on any renderer
Status: superseded by 0465
Date: 2026-12-08   Decided by: the user (via the hardening-plan session)
Tags: shaders, perf, release   Tickets: PERF.60, PERF.15

## The user's words
> Ok, lets do for 16 always

(The answer to whether to limit shaders to 16 texture inputs always, not only where a driver needs it; relayed by the hardening-plan session.)

## Context
The lowest hardware the release stands behind is the tester's Intel MacBook Pro with a Radeon Pro 5300M (ADR 0292); macOS OpenGL gives a fragment shader 16 textures on every Mac. Only the land shader, `world_terrain.gdshader`, is over 16 declared texture inputs (30 and 42 on Forward+ and Mobile, 23 and 35 on Compatibility, by variant); every other shader declares 7 or fewer (`tools/shader_inputs.py`).

## Decision
1. No shader variant declares more than 16 texture inputs, on any renderer: Forward+, Mobile and Compatibility (no shader branches on Mobile against Forward+, so one count covers both).
2. The land's variants over 16 are exempt by name in `tests/shader_inputs_ratchet.json`, each with its present declared count as a ceiling that only falls, in the change that lowers the count. A ceiling rises only by the user's word.
3. PERF.15 lowers the ceilings. The exemption list is empty when PERF.15's slice 2 and the plain land have landed.
4. `tests/test_shader_inputs.py` holds the tree to this; `tools/shader_inputs.py` counts.

## Why
- A shader over the driver's limit fails to compile or draws wrongly on the lowest bar machine, which is the one the release promises to start on.
- A rule over every shader stops a new shader from adding the next ten inputs unseen.

## Consequences
- A new shader or variant with 17 inputs fails the gate with its name and count.
- A variant made in code (`LandBake.variant()`) is named in the data file or its count is never taken.

## Sources
ADR 0292; PERF.60; PERF.15; `docs/manual/tests-and-gates.md`, "shader_inputs.py".
