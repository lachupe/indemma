# 0465 — The lowest machine the release stands behind, and what it binds
Status: accepted
Date: 2026-12-21   Decided by: the user (source decisions 2026-12-08 and 2026-12-09)
Tags: release, render, shaders, perf, start-up, launcher   Tickets: FIX.996, FEAT.556, FEAT.567, FEAT.569, FEAT.573, PERF.15, PERF.60, PERF.64

Note: Accepted (merges three accepted decisions; no new rule).

## Evidence
- 2026-12-08: "We need to set the lowest bar, i think this radeon is fine to be it" (0292); on 16 texture inputs: "Ok, lets do for 16
  always" (0293)
- 2026-12-09 (0298): "I see 20 as bare minimum for everything. 30 would be great."; on input and output: "0ms delay is the goal ...
  we just need to be very careful and not add more then a frametime of 30fps"; on crash reports: "Agreed, ask the user always
  though. ... But no private stuff! No names, any private numbers, files."

## Decision
**The bar** (from 0292)
1. The lowest machine is the Intel MacBook Pro with a Radeon Pro 5300M (4 GB, beside an Intel integrated GPU; 16 GB RAM, macOS
   14.7.1). Every shader, texture and start-up step stays inside its limits:
   - OpenGL 4.1: 16 textures a fragment shader (80 combined), 4096 fragment uniform components.
   - Vulkan through MoltenVK: 128 sampled images and 16 samplers a stage, 64 KiB uniform buffers.
   - 16384 texels a side, 2048 array layers; BC compression, no ETC2 or ASTC; about 4 GB of graphics memory.
   - The macOS GPU watchdog ends any one piece of GPU work that runs too long.
2. "Stands behind" means: the game starts there with no flags and no hand-edited file, takes input, and is playable on the lowest
   preset. Full looks are not promised.
3. Hardware below the bar in any line is not promised. The game still tries its safest settings and says so.
4. No Mac of our own for now: Mac proof rides the releases, through the landing coordinator and the tester. (from 0298)

**Shader inputs** (from 0293)
5. No shader variant declares more than 16 texture inputs, on Forward+, Mobile or Compatibility. `tools/shader_inputs.py` counts;
   `tests/test_shader_inputs.py` holds it. A variant made in code is named in `tests/shader_inputs_ratchet.json`.
6. A ceiling in that file is an exemption by name with its present count. It only falls, in the change that lowers the count, and
   rises only by the user's word. The list is empty today.

**Speed and delay** (from 0298)
7. 20 frames a second is the bare minimum everywhere, the bar machine included; 30 is the aim. "Playable" in 2 means 20.
8. From the player's input to the command being sent, and from output arriving to it being shown, matters more than the frame
   rate. The client adds at most one frame of 30 fps (33 ms) to either; the aim is none. PERF.64 measures and guards it.

**First start and crash reports** (from 0298)
9. The launcher decides the first preset before the game starts, from a rough table over what it can ask the machine (GPU
   generation, RAM). A machine rated high is offered the top preset. An unknown one starts on Forward+ with a middle preset: the
   main features on, not everything at its maximum. The fragile list (`data/render/adapter_rules.json`) wins over the table.
10. The player is asked every time before a crash report is sent. The ask does not need the data programme's consent; that consent
    may be the ground a report is sent on, never a replacement for the ask.
11. A report holds nothing private: no names (player, character, profile, machine, account), game text or typed commands, pass
    phrases, addresses (network, e-mail), paths or file names, file contents, window titles, serial numbers or hardware ids,
    nor the install id. The user may add to the list.

**Dates** (from 0298)
12. No hard dates. The aim was a feature freeze on 2026-12-17, stabilisation and heavy testing to 2026-12-22 and release on
    2026-12-22, adjusted as we go.

## Why
A shader over the driver's limit fails to compile or draws wrongly on the machine the release promises to start on, and a rule
over every shader stops a new one from adding the next ten inputs unseen.

## Consequences
- The speed target stays the laptop of [0031](0031-renderer-by-gpu.md); the bar is about limits and driver strictness.
- Not yet decided: a budget for one piece of GPU work. The RAM requirement is ADR 0469's (about 14 GB).
- Open: whether Compatibility must work on the bar machine (its input limit is now met); what "shaders amount" means in the
  first-preset table. (from 0292, 0298)

## Replaces
- 0292: carried in 1-3. Dropped: "the land needs more [than 16] today" (PERF.15 is done).
- 0293: carried in 5, 6. Dropped: the land's exemptions and PERF.15's duty to lower them (the ratchet's list is empty).
- 0298: carried in 4, 7-12. Dropped: decision 4, the plain land for Minimum (the user, 2026-12-10, on FEAT.566: "Drop it");
  decision 5, the land shader's own session (PERF.15 and PERF.62 done); decision 9, the priority of 2026-12-09 (that day only).

## Sources
ADRs 0292, 0293, 0298; FEAT.566; docs/renderer-choice.md; vulkan.gpuinfo.org report 35836, opengl.gpuinfo.org report 8164.
