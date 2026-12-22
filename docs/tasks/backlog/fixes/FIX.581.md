---
id: "FIX.581"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-11-27"
---

# FIX.581 — The start's shader warm-up stays off for good after two killed starts
Area: start warm-up sentinel (`src/runtime/render/shader_warmup.gd`, sentinel_start())

## Goal and scope

Two starts that die in or right after the warm-up switch it off on that renderer, adapter and driver
(DEATHS_MOST, a guard against the GPU hang of 2026-10-02). On 2026-11-20 the laptop's two morning starts were killed
in the land shader's endless compile (FIX.572); once the shader was fixed the warm-up stayed off, because only a new
driver or `--warm-up=on` brought it back, and the game said so only in its log. The user thought it was on.

## Acceptance

- A device the pass is off on is tried again once RETRY_HOURS (24) have gone by since the last death was found; a
  death of that try counts on and starts the wait again.
- The log line says when it comes back.

## Decisions and evidence

- A clean quit already removes the pending file (ShaderWarmup._exit_tree()): only a hung or killed start counts.
- A key on the game's shader sources was weighed and not taken: it needs a fingerprint of every shader at start; a
  day's wait catches a fix all the same.
- Not done: a notice on screen while the pass is off (the start's screen text is kept small); the log's graphics
  line has it (warm_sentinel).

## Handoff / resume

Updated: 2026-11-20
Commit: branch fix/573-land-bake-wait
Implemented: RETRY_HOURS in sentinel_start(); tests/warmup_default_smoke.gd checks it
Validation: warmup_default_smoke, quick gate
Next action: land with FIX.573
Blockers / unverified: none
