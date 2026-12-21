# 0271 — The held set is generated from the game's catalogues; a kind drawn but not held is logged, not recorded
Status: accepted (items 1, 2 and 3 implemented; item 3 by PERF.126, 2026-12-17)
Date: 2026-12-06   Decided by: Fable, as lead and decision maker (the user, 2026-12-06: "Let fable be the lead, judge and designer. Use as advisor, reviewer and decision maker."); the user may overrule it
Tags: start-up, render, perf   Tickets: PERF.18
Revises: [0243](archive/0243-a-first-start-waits-for-the-shipped-kinds-and-its-first-view-kinds-fro.md) item 2 (moot: no shader is made in code), and item 1's feed from earlier play once item 3 lands

## Evidence
Decision D2 of the PERF.18 design review (2026-12-06): "Once the shipped set is generated from everything the game can
draw, may the per-machine record stop feeding the warm-up, and become a log line that a kind was missed (which then
becomes a ticket)? Recommended: yes." Answered yes, decided by Fable, 2026-12-06. Brought onto main 2026-12-16 from the
branch perf/18-warm-gaps, after FIX.996 S10 (`ShaderWarmup.pick()`, the needs by place, heavy and setting) had landed.

## Context
The held set (`data/render/warm_kinds.json`) was a recording of one headless walk copied by hand; each machine healed it
with its own record (`user://warm_kinds.json`), which helped only the next start, in the tail. The test machine's record
of 2026-12-04 held 199 kinds, none shipped: 112 unmakeable code hashes and 87 makeable kinds the shipped set lacked. On
2026-12-16 the copied set still named a land shader deleted days before, and the arrival in Bree drew 12 kinds it lacked
(PERF.112's Bree tail evidence), one of them a shader made in code that no list can name.

## Decision
1. `data/render/warm_kinds.json` is written by `tools/warm_kinds.sh` only (`--check` and `tests/warm_kinds_smoke.gd`
   fail when it is stale). Each kind names its source: `figure` (every player body and creature model through
   `EntityView`), `catalogue` (the kits', containers' and weapons' models, with their own materials and through
   `Palette.shade()`), `walk` (a headless recording of the towns and caves, `--walk`, for what is built in code; a walk adds to
   the walk's kinds, and a kind leaves when it can no longer be made). The
   twins stay derived at the start (`ShaderWarmup.twins()`, the one twin rule). The `needs` table (FIX.996 S10) is kept
   by the tool; a need or a kind naming no shader is left out and said.
2. Every spatial shader the game draws is a `.gdshader` file, variants by `#define` and `#include`; none is made from
   text in code (facts row `render.shader_files`, a forbid on `Shader.new()` under `src/`). A kind's id is its path, which
   the held set and the release's shader baker can name.
3. Nothing from earlier play feeds the warm-up: `user://warm_kinds.json` is no longer read or written. A kind drawn that
   the held set lacks is one log line ("drawn but not held") and a running count in the long-frame log; the tour reports
   it, and a ceiling that only falls holds it.

## Why
A list derived from what the game can draw has no gaps a walk missed, and a miss named in a log becomes a fix at the
source instead of a per-machine patch.

## Consequences
- A cold first start may compile more kinds than before; S10's pick() still decides which hold the load and which go to
  the tail.
- What is built in code is still a recording (the walk) until the bake lists its kinds.
- Online Play still waits for the whole pass, tail included (ADR 0209 item 3, ADR 0242).
- PERF.39 may later bake only the kinds the held set names.

## Sources
PERF.18; PERF.112 (Bree tail evidence, 2026-12-16); FIX.996 S10; tools/warm_kinds.sh, tools/warm_kinds_census.gd,
src/runtime/render/shader_warmup.gd (read_kinds, twins, pick), src/runtime/render/warm_materials.gd.
