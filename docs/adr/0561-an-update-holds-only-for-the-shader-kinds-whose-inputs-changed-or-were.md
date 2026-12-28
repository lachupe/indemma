# 0561 — An update holds only for the shader kinds whose inputs changed or were never compiled here
Status: accepted, revised in part by 0576
Date: 2026-12-26   Decided by: the user (the goal, chosen from offered lines); the rule for 0478 items 7 to 9 by the Performance session
Tags: start-up, render, shaders, perf   Tickets: PERF.225, PERF.226

## Evidence
2026-12-26: the user was offered three lines and answered "All three". The offered lines, their text and not the user's words:
"I stop the rewrites during play and save once at quit"; "I also make an update recompile only the shaders it changed"; "I also
find the outdoor shaders the start misses; this takes longest".

## Context
Under 0478 item 8 an update that changed one shader made a start cold for every kind: 405 kinds and 381 s in the laptop log of
2026-12-26.

## Decision
Revises 0478 items 7 to 9.
1. The stamp also names, for each kind that was drawn, a hash of its shader's text with includes and of the code settings, and
   the warm-up's recipe number (`ShaderWarmup.RECIPE`).
2. After an update, a kind whose inputs changed, and a kind never compiled here, is cold and is compiled before the player
   enters. Inputs: its hash, and for every kind the engine, the device, the view settings, the lighting groups, the recipe
   number and a pipeline and shader cache that are still there and no smaller.
3. An unchanged kind is treated as on a proven warm start: replayed in the tail. One that compiles from source there removes
   the stamp's trust.
4. 0478 item 12 and the cold rule of item 10 stay as they are.

## Why
The player waits for what the update changed, not for everything.

## Consequences
`ShaderWarmup.RECIPE` is raised by hand when the pass, target, instancing or the way a kind is drawn changes; no test can fail
when it is not. The check in the tail counts shader cache files, so it sees source compiles, not pipeline-only ones.

## Sources
PERF.226; `src/runtime/render/shader_warmup.gd`, `shader_catalogue.gd`; docs/current/world-streaming.md.
