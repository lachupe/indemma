---
id: "PERF.18"
kind: "perf"
status: "open"
priority: "P1"
area: "perf"
renamed_from: ["FEAT.346"]
owner: "Release train"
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

Assigned 2026-12-06 to Release train, with a Fable advisory review before implementation and after. The user, 2026-12-06 (verbatim): "I want the following tickets to be tackled: perf 14, perf 11, perf 3, perf 10, perf 2, and in the end perf 50 / release train should take: perf 18 perf 24 / bake reshaping takes: perf 15, perf 38 and perf 37 / Do a fable advisory review before implementation and after"
- D1, 2026-12-06, the user ("I guess it is ok"): the acceptance becomes "no pipeline a frame waits for after the
  start; the background specialised ones counted and reported".
- D2, 2026-12-06, decided by Fable (the user: "Let fable be the lead, judge and designer."): once the shipped held
  set is generated, the per-machine record stops feeding the warm-up and becomes a log line naming the missed kind;
  a new ADR supersedes that part of ADR 0243 (in the branch that generates the set).
- Design: `<storage>/fable-perf18-24/DESIGN-REVIEW.md` section 1 (Fable, 2026-12-06).
- Q1, 2026-12-06, decided by Fable (`<storage>/perf18/FABLE-DECISION-Q1-Q2.md`): the census's geometry built in
  code comes from a source "room" (every room through its owner, headless), owner functions for builders outside
  rooms, the walk a remainder that only shrinks; guards: every spatial shader file held on a format (a ratchet from
  15 to 0), rooms a subset, not a snapshot.
- Q2, 2026-12-06, decided by Fable (same file): no shader is made on the main thread; a worker job makes the kick's
  shaders and the proof's ticket is taken after the job ends, behind a spike; one new shader a frame only if the
  measurement shows every front end under 5 ms; no material RID before the proof.
- Fable, same file: at least 10 of the cold tour's 15 blocking pipelines (Bree's last bridge) are not census misses;
  they are named first (the tour's RISE lines: which counter rose and the pieces that entered the tree just before).
- The implementer's correction to Q1, accepted by the coordinator 2026-12-06: the room source builds each room through
  MapWindow.make_room(), not MapRoomView.build_map_room() alone; make_room() also lays the props, gem, bridge ends,
  lava and ice coat, so only it is "exactly what play draws", Fable's own reason for the source.
- Measuring tools for that window: tools/perf_tour.gd prints a RISE line for each frame whose mesh, surface or draw
  counter rose; tools/kick_cost_probe.gd measures, cold and one shader a frame, the main thread's cost of making the
  held set's materials and of WarmMaterials.all() (`perf` is not on the test machine); tools/room_census_sample.gd
  builds a spread of rooms through MapWindow.make_room() and reports seconds a room, memory and the kinds not held.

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

### 2026-12-06 07:23-08:02: first timing window (the test machine, Forward+, NVIDIA, off screen under Xvfb)

Main-thread held time and counters, not frame length (Xvfb's copy-back is about 37 ms a frame). Before = e8b6088d77
(the old warm-up, on PERF.39's base); after = this branch at 5e7cd24ea3. One run each; the second runs are still owed.

Cold start, walk from 1578 into Bree (tools/long_frames_probe.gd, warm-up on), empty Godot and driver caches:

| Run | Kinds shown | Pass, held part | Pipelines in it | First view held | Tail (twins) | Loading / settled | Walk's worst frame | Draw-time pipelines in the walk |
|---|---|---|---|---|---|---|---|---|
| after (run.sh) | 177 / 177 | 54.2 s | 420 | 12.5 s | 315 in 19.4 s | 63.4 / 94.4 s | 320 ms | 1 |
| after, baked export | 177 / 177 | 49.8 s | 419 | 11.9 s | 315 in 19.0 s | 56.1 / 86.2 s | 491 ms (cave_shell) | 1 |
| before, PERF.39's baked build | 123 / 124 | 60.7 s | 303 | 15.2 s | 195 in 36.7 s | 67.5 / 118.3 s | 1237 ms (draw 1069) | 1 |
| before (run.sh) | failed: the before worktree lacked its land file; to rerun | | | | | | | |

No long frame of any walk's frame log had a blocking pipeline in it.

The load test tour, full preset, cold caches:

| Run | Blocking pipelines (mesh + surface + draw) | Specialised | Unheld kinds | Frames held past 100 ms | Held p99 | Held worst | GPU |
|---|---|---|---|---|---|---|---|
| after | 15 (Bree's last bridge 10, Mirkwood's crack 5) | 100 | 2 | 348 | 371 ms | 740 ms | 9.25 ms |
| before | 36 | 113 | - | 351 | 359 ms | 866 ms | 9.24 ms |

The warm tours of this window are not comparable (one cache folder for both: each warm run sat on the other's
caches); rerun each right after its own cold one.

The two long frames explained: the 2.2 s frame of the proof check (975 ms this time) is the proof's first frame,
render CPU 947 ms with the surface counter +124: the renderer compiling the new materials' shaders on the main
thread in one frame. The warm-up's 563 ms frame is the same: its slowest steps are "making the materials" (591 to
753 ms). Not a pipeline wait.

Next:
- why eyes.gdshader (format 23) and one standard-material kind escape the census (the tour's log names them; also
  LandBake's two shaders made in code, PERF.38);
- the pass spreads the materials' shader compiles by what they cost, not by a count a frame;
- rerun the before cold start and the warm tours, then the second run of each; then the acceptance (D1): no
  blocking pipeline after the start.

### 2026-12-06 08:33-08:43: the blocking pipelines named (second window)

The tour prints a RISE line for each frame whose mesh, surface or draw counter rose, with the kinds that entered the
tree in the three frames before. Cold, full preset, Forward+, off screen: 14 blocking (Bree's last bridge 9, Mirkwood's
crack 5); the two legs again: 15 (9 and 6). Every one of them is in a RISE line.

| Leg | Frame | mesh | surface | Not held among the kinds entering | Cause |
|---|---|---|---|---|---|
| Bree's last bridge | 2913 | 0 | 1 | none | a held kind still asked for (to find) |
| Bree's last bridge | 2916 | 4 | 1 | LandBake's land shader (`code:` on format 9) | mesh: not a global feature (design item F does not apply): the MESH counter counts a mesh resource loaded with its own materials; the rerun (12-06 11:29, cage, frame 6316, mesh 4) names the kit models first loaded in the three frames before: wall.glb, Crops_Wheat_Patch.glb, rock_tallE.glb, Thicket_Forest_Edge_Dense.glb (and grass_large.glb, Rustic_Bush_D.glb made from loaded scenes); their kinds count as held (the line's unheld lists only the land's code shader), so the held kind does not cover what the engine compiles for a mesh loaded with its own materials (Fable's cause 3, to find); surface: the land |
| Bree's last bridge | 2923 | 0 | 2 | the land shader | the land (PERF.38) |
| Bree's last bridge | 2946 | 0 | 1 | the land shader | the land (PERF.38) |
| Mirkwood's crack | 3583 | 0 | 1 | the land shader; the cobweb silk (standard, format 7) | census (room source) or the land |
| Mirkwood's crack | 3588 | 0 | 4 | the silk; eyes.gdshader on format 23; the land shader | census (room source) and the land |
| Mirkwood's crack | 3598 | 0 | 1 | the silk; eyes; palette_fade.gdshader on format 17; the land shader | census and the land |

The land's code shader goes to the Bake reshaping session (PERF.38: LandBake's variants as files, design 1.6).
Measured in the same window: making a material, one shader a frame, cold: standard materials median 0.1 ms (largest
1.5), twelve at once 16 ms; shader files median 7 ms, 18 of 24 over 5 ms, terrain_land 313 ms; WarmMaterials.all()
in one frame 127 ms. By Fable's rule (any front end 5 ms or more) the pass makes its shaders in a worker job (option
C). A sample of 500 rooms through MapWindow.make_room(): 23 ms a room, 5.8 to 6.5 GB, the whole map about 11 minutes;
7 kinds not held (the silk, eyes, lava, ice_coat on four formats).
