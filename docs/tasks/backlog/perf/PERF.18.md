---
id: "PERF.18"
kind: "perf"
status: "open"
priority: "P2"
area: "perf"
renamed_from: ["FEAT.346"]
owner: "unassigned"
stage: "gate"
branch: "fix/821-start-round1"
---

# PERF.18 — shader compiles in play: close the warm-up's gaps
Depends on: PERF.1 (the load test tour)
## Goal and scope

With the warm-up on, a walk still compiled pipelines in play: 455 specialization compiles over 134 long frames
(laptop, 2026-11-20); the start's warm-up reports 44-46 of 252 kinds that could not be made. First the user's question:
why did the warm-up not catch them? Likely causes to check: kinds it cannot make (44-46 each start), specialization
variants that depend on the real conditions of a draw (lights, shadows, fog, the land bake's own viewports), kinds
first met after the start that the record only learns for the next run. Then close the gaps.

## Acceptance

- The reasons written down, per kind of miss.
- The tour compiles no pipeline after the start (warm caches).

## Validation

the load test tour (PERF yardstick, PERF.1) before and after, on the ThinkPad and on arch; the numbers in this ticket; quick gate.

## Decisions and evidence

storage/perf/laptop-7fps-2026-11-20/NOTES.md step 4; FIX.572/573 (the land's variants).
Filed from the performance draft of 2026-11-21 (the user's list, in the user's order, and the additions); to refine, with a
Fable adviser where a design call stops it.

## Later findings (2026-11-21)

Cold start on the ThinkPad: the warm-up made 434 pipelines in 206 s (475 ms each), 208 of 252 kinds shown, 44 could not be
made; warm: 417 in 12.7 s. Its sentinel had switched it off for a day after two killed starts (FIX.581: now retried after 24 h).

## Handoff / resume

Updated: 2026-11-21
Commit: ticket only
Implemented: nothing yet
Validation: none
Next action: refine, then measure with the tour
Blockers / unverified: the tour (PERF.1)

## Later findings (2026-11-27, Godot features study)

arch, Forward+, empty caches, warm-up on (default), the long frames walk from 1578 into Bree: the warm-up took 115.8 s
(292 pipelines, 121 of 122 kinds, 1 not made), and still one 9.7 s frame on the approach (`kit.load`, main thread
blocked 9.4 s): the kits' own imported materials are not among the warm kinds. Warm-up off: 27.2 s at the same place;
warm caches: worst 1.0 s. docs/perf/godot-features-study-2026-11-27.md section 3; the shader baker trial is PERF.39.
