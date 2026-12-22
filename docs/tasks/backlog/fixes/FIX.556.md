---
id: "FIX.556"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-11-20"
---

# FIX.556 — Speed probes measure an empty view while the shader warm-up holds
## Goal and scope

Laptop perf report 2026-11-18, finding 4: with the shader warm-up's default on the laptop adapter (hold=hidden),
render_probe and frame_cost_probe measure an EMPTY view (vis_draws 0) for up to 300 s + 120 s. The probes must wait for
ShaderWarmup to end or refuse. Their fresh data folder also lacks cache/spaces (load 305 s -> 32 s with it).

## Acceptance

- A probe never reports numbers of an empty view; it waits for the warm-up or exits with a reason.

## Handoff / resume

Updated: 2026-11-18 CET
Next action: none yet.
