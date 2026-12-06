# 0271 — The held set is generated from the game's catalogues; a kind drawn but not held is logged, not recorded
Status: accepted
Date: 2026-12-06   Decided by: Fable, as lead and decision maker (the user, 2026-12-06: "Let fable be the lead, judge and designer. Use as advisor, reviewer and decision maker."); the user may overrule it
Tags: start-up, render, perf   Tickets: PERF.18
Supersedes: [0243](0243-a-first-start-waits-for-the-shipped-kinds-and-its-first-view-kinds-fro.md) items 1 and 2, in what feeds the warm-up

## The words
Decision D2 of the PERF.18 design review (`<storage>/fable-perf18-24/DESIGN-REVIEW.md`, section 5): "Once the shipped
set is generated from everything the game can draw, may the per-machine record stop feeding the warm-up, and become a
log line that a kind was missed (which then becomes a ticket)? Recommended: yes." Answered yes, decided by Fable,
2026-12-06.

## Context
The held set (`data/render/warm_kinds.json`, 78 kinds) was a recording of one headless walk copied by hand; each machine
healed it with its own record (`user://warm_kinds.json`), which helped only the next start, in the tail. The test
machine's record of 2026-12-04 held 199 kinds, none shipped: 112 unmakeable code hashes and 87 makeable kinds the shipped
set lacked. A record per machine hid the gaps: every player paid the first stall and nobody heard of it.

## Decision
1. `data/render/warm_kinds.json` is written by `tools/warm_kinds.sh` only (`--check` and `tests/warm_kinds_smoke.gd`
   fail when it is stale). Each kind names its source: `figure` (every player body and creature model through
   `EntityView`), `catalogue` (the kits' and weapons' models through their owners, their own materials and the palette's
   through `Palette.shade()`), `walk` (a headless recording of the six places, `--walk`, for the geometry built in code
   until the bake lists it), `twin` (derived by `MaterialLibrary.twins_of()`, the one twin rule).
2. A first start holds every kind but the twins, the figures' first; the twins compile in the tail after the view
   (`ShaderWarmup.held_and_later()`). The plain pass and `--warm-twins=held` hold them all.
3. Nothing from earlier play feeds the warm-up: `user://warm_kinds.json` is no longer read or written. A kind drawn that
   the held set lacks is one log line ("drawn but not held") and the running count `unheld_kinds` in the long-frame log;
   the tour reports it (`unheld`) and `tests/unheld_kinds_ratchet.json` holds a ceiling that only falls.
4. Online Play still waits for the whole pass, tail included (ADR 0209 item 3, ADR 0242).

## Why
A list derived from what the game can draw has no gaps a walk missed, and a miss named in a log becomes a fix at the
source instead of a per-machine patch.

## Consequences
- A cold first start compiles more kinds than before; PERF.18's M3 measures by how much.
- The geometry built in code is still a recording until the bake lists its kinds (PERF.18 DESIGN-REVIEW 1.6).
- PERF.39 may later bake only the kinds the held set names.

## Sources
PERF.18; `<storage>/fable-perf18-24/DESIGN-REVIEW.md` sections 1.2 (RC1, RC1b), 1.3 A, 5 (D2); tools/warm_kinds.sh,
tools/warm_kinds_census.gd, src/runtime/render/shader_warmup.gd (held_and_later, note), material_library.gd (twins_of).
