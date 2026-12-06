---
id: "PERF.18"
kind: "perf"
status: "open"
priority: "P1"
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

- D1, 2026-12-06, the user ("I guess it is ok"): the acceptance becomes "no pipeline a frame waits for after the
  start; the background specialised ones counted and reported".
- D2, 2026-12-06, decided by Fable (the user: "Let fable be the lead, judge and designer."): once the shipped held
  set is generated, the per-machine record stops feeding the warm-up and becomes a log line naming the missed kind;
  a new ADR supersedes that part of ADR 0243 (in the branch that generates the set).
- Design: `<storage>/fable-perf18-24/DESIGN-REVIEW.md` section 1 (Fable, 2026-12-06).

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

### 2026-12-04: slice of PERF.50 (blocked frame time under 15 ms)

Part of PERF.50 (one frame budget, a long-frame breaker, a ratchet); the C++ client engine is on hold, so this is the route. Priority raised to P1. 
The user, 2026-12-04 ~19:50: "About the C++ engine, lets no push this right now. Points: * transcript stays an issue * keybinds are ugly * networking is in c++ already, client directly should not have any issues, i guess? * engine in C++ will requre a rewrite in case we manage to go web, right? webassembly wont work, right? So, we got to focus on frame time, async processing and similar things. Frame time may be high, but blocked frame time must be below 15ms or so. If we will not manage to get that - then we need C++ engine etc. Write everything down in tickets (update PERF tickets), align with laptop and second agent on arch. Push for stabilization, but we shall place this topic higher on priority list." Earlier: "Player keypresses MUST be processed instantly."

### 2026-12-05: the profile editor's figures (PERF.52)

The figure previews draw at MSAA 4x in their own worlds, a sample count the warm-up's view never draws at, so warmed
kinds compile again there (18 pipelines over 59 bodies against 8 without MSAA, worst frame 59 ms against 35 ms); cold,
the first body's frame is about a second. Numbers and the proposed fix: PERF.52, "Later findings (2026-12-05)".

### Slice 2026-12-05 (perf/warm-figures-1205, PERF.52)

The figure previews' share: FigureStage (no MSAA, a figure shown once its pipelines are through) and CompileWait (the
warm-up's "compiled" rule, one owner) landed with PERF.52; Medieval_Woman's kind added to the held set; a check that
every player body's kinds are held. The tour's "no pipeline after the start" is not measured here: PERF.18 stays open.

### Slice 2026-12-06 (perf/18-warm-gaps, WIP, not for landing yet)

- The proof (CompileWait, a marker rendezvous) built; spike checks 1-4 pass on the test machine: never early (K = 1..36
  tasks, high and low priority, with a stream behind: late 1-42 ms); cold off screen the reveal frame after a proof is
  short (draw counter flat, specialised +117 in the background); a cold start with the map: the pass ends, 299
  pipelines in 51.7 s in 11 batches and 16 proofs.
- Every spatial shader outside LandBake is a file; Shader.new() forbidden in src/ (LandBake known, PERF.38).
- The held set generated (ADR 0271): tools/warm_kinds.sh (`--walk`, `--check`), tests/warm_kinds_smoke.gd; the twin
  rule in MaterialLibrary.twins_of(); the per-machine record deleted; the detector line "drawn but not held", the
  long-frame log's unheld_kinds, the tour's `unheld` column, tests/unheld_kinds_ratchet.json.
- Not yet: the census of items, portal/mouth/door models, smial, ship, gem leaves, bridges, herbs (the walk and the
  detector cover them); the measurements M1-M6; the tour's pipeline column split.
