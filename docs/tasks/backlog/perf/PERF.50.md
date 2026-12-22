---
id: "PERF.50"
kind: "perf"
status: "open"
priority: "P1"
area: "perf"
renamed_from: []
owner: "Coordinator"
---

# PERF.50 — Blocked frame time under 15 ms: one frame budget, a long-frame breaker and a ratchet
## Goal and scope

The user, 2026-12-04 ~19:50, verbatim: "About the C++ engine, lets no push this right now. Points: * transcript stays an issue * keybinds are ugly * networking is in c++ already, client directly should not have any issues, i guess? * engine in C++ will requre a rewrite in case we manage to go web, right? webassembly wont work, right? So, we got to focus on frame time, async processing and similar things. Frame time may be high, but blocked frame time must be below 15ms or so. If we will not manage to get that - then we need C++ engine etc. Write everything down in tickets (update PERF tickets), align with laptop and second agent on arch. Push for stabilization, but we shall place this topic higher on priority list."
Earlier the same evening: "Player keypresses MUST be processed instantly." and "Are there any other options to set sort of circuit breakers, make sure frames do not block longer then say 16ms?"

**Blocked frame time** = the time the main thread is busy on our own work or waits (file loads, builds, shader compiles, presents) in one
frame, as distinct from total frame time (a frame may be long because the GPU is slow; the main thread must still never be held).
Goal: no main-thread block over about 15 ms in warm play. Total frame time may stay high for now.

Parts:

- (a) **One owner of main-thread work.** FrameBudget (src/runtime/core/frame_budget.gd) becomes it: every builder (rooms, sides, props,
  land, dressing) works in slices and yields when its share (about 6-8 ms of the frame) is spent; work that cannot be sliced moves to a
  thread (WorkerThreadPool). Today MapWindow owns a budget and the land keeps its own (WorldTerrain PREPARE_BUDGET_USEC); the header says
  the shared budget joins later.
- (b) **The breaker.** Every frame over budget is logged with its culprit (the existing MainThreadWaits watcher samples what the main
  thread waits on; its AFTER_USEC is 50 ms today and must come down to the budget to see 15 ms blocks, to be checked for cost). First a
  warn line; then a ratchet test: the count of blocked frames over 100 ms, then over 33 ms, then over 15 ms, in a fixed tour, may only fall
  (like tests/way_plate_ratchet.json; a rule on the count, never a recorded golden).
- (c) **A meter.** Blocked ms per frame and the worst per minute in frames.jsonl and in the perf tour's table (warn only).
- (d) **Slices**, in order of what they cut (FABLE-input-first.md section 3, <storage>/coordinator/):
  1. PERF.14 room building off the main thread (side_draw 500-900 ms in Bree, warm or cold; first slice: side pieces unpacked per tile on
     a worker) with FEAT.505 slice 3 (side pieces as whole MultiMesh buffers; FABLE-godot-hunt.md P3) as its means, and PERF.36 (baked
     room tiles) behind it.
  2. PERF.3 never wait for a file in a frame, with PERF.11 (threaded loader everywhere): kit.load 1.1-27 s, the worst frames measured.
  3. PERF.18 shader compiles in play, with PERF.39 (shader baker trial): 455 compiles over 134 long frames on the laptop.
  4. PERF.45 frame time +55 % since s1127p (48 to 75 ms median): steady-state, every key pays it.
  5. PERF.2 memory fits, never swaps (page-in frames 2.4 s on arch, 10.1 s on the laptop).
  6. PERF.20 fewer scene nodes.
  7. FIX.898 hidden or covered window blocks on present (1 fps for 24 min): a block the breaker must also see.
- (e) **Link thread (optional slice, the user to confirm).** MUME's socket poll (CoreTransport.poll, src/runtime/session/core_transport.gd)
  runs once per frame on the main thread, so a long frame still delays text and commands even though the MUME core is C++. A GDScript
  Thread owning the socket (no new C++ engine; the core only needs one fixed thread, not Godot's main one) takes the network out of the
  frames' blast radius. Cheap (1-2 sessions), works on desktop; the web export drives it inline (poll in the frame, as today). Plan and
  probe (tests/link_stall_smoke.gd, a fake MUME while the main thread blocks 500 ms): FABLE-input-first.md sections 2a and 4.
- (f) **Decision recorded: the C++ client engine is ON HOLD** (the user's word above): binds, aliases and actions native, native key
  readers, the stall pane. Revisit only if blocked frames cannot be brought under about 15 ms (FABLE-native-input.md has the plan).
  Web note: GDExtension C++ can build for the web (WebAssembly) but needs threads and SharedArrayBuffer (to be checked), and per-OS key
  readers do not exist there (to be checked); a native engine would be a second path for the web build. Staying in GDScript with
  slices and workers keeps one path.

Fact and owner: new: main_thread_frame_budget (owner FrameBudget; every builder asks it, none keeps its own time cap); add the row with
its drawn_check in the same branch as the first slice.

## Acceptance

- One shared budget: no builder keeps its own millisecond cap; a contract test forbids a second (ratchet to 0).
- In the fixed tour, warm play: frames with main-thread block over 100 ms = 0, then over 33 ms = 0, then over 15 ms below an agreed
  small count; each step a ratchet that only falls. Cold start (warm-up) is outside this goal.
- Every long frame in frames.jsonl names its culprit; the perf tour prints blocked ms (median, p99, worst per minute).
- The slices above each carry their own before/after numbers from the tour in their tickets.

## Validation

perf_tour.sh (`--mode=gpu`, state the preset; before = the previous landing.log line) before and after each slice; the ratchet test;
quick gate. Never judge by total frame time alone.

## Decisions and evidence

Assigned 2026-12-06 to Coordinator, with a Fable advisory review before implementation and after. The user, 2026-12-06 (verbatim): "I want the following tickets to be tackled: perf 14, perf 11, perf 3, perf 10, perf 2, and in the end perf 50 / release train should take: perf 18 perf 24 / bake reshaping takes: perf 15, perf 38 and perf 37 / Do a fable advisory review before implementation and after"


- 2026-12-04, the user: frame time first, C++ client engine on hold (words above). Placed higher on the priority list; PERF.14, 3, 11,
  18, 45, 2, 20 raised to P1; PERF.36 and PERF.39 follow their parents.
- Evidence: <storage>/coordinator/FABLE-input-first.md (paths, long frames, ranking), FABLE-native-input.md (what the native route
  would buy), FABLE-godot-hunt.md (P3 MultiMesh buffers).
- Open for the user: confirm (e) the link thread.

## Handoff / resume

Updated: 2026-12-04 Europe/Berlin
Commit: ticket only
Implemented: nothing
Validation: none
Next action: slice 1: the meter and the warn line (c, b first half), then the first PERF.14 slice; ask the user about (e).
Blockers / unverified: the web facts marked "to be checked"; the user's word on (e).

### 2026-12-07: confirmed budget and readback defects

[Rendering proof](../../../perf/rendering-proof-2026-12-07.md): FIX.992 reproduces a normal streaming operation spending
20.103 ms inside a named scope while leaving 5.977 ms of its initial 6 ms cap. `charge_split()` subtracts attributed scope
time, but those scopes do not consume the cap. A fix must make complete-interval charging independent of attribution;
this is distinct from slicing an indivisible room or filler chunk. The body's `close_spent()` is a working separate path.

FIX.991 reproduces a cached foliage-material request waiting for pending GPU work through a surface-bounds lookup that
bypasses readback accounting. Both findings have controlled probes on main 151fe3ff5b; neither is implemented by the study.
The existing `over` flag excludes forced work and cannot stand in for the held-time target.

## Branch notes 2026-12-16 (branch cleanup)

Notes from branch perf/tours-2026-12-07 copied 2026-12-16; branch deleted. Its 40 tour rows (sets k-n, 2026-12-07, roads route of 3 legs, warm, Forward+ off screen) are appended to docs/perf/tour-results.md (the columns fit) and its five summary rows to docs/perf/progress.md. Summary (total over roads 3, two repeats each): k, main 28bf5e34e4 on arch full: walk 15.9-16.4 fps, stay 22.6-22.8, held past 100 ms 54-64; same code 151fe3ff5 on arch full 16.4-16.5 / 22.4-23.4, held past 100 ms 50-58, Mirkwood GPU 15.3-16.8 ms; l, arch laptop preset: 17.7-18.0 / 29.0-29.1, held past 100 ms 17-24, Mirkwood GPU 16.4-16.9 ms; m, laptop (edit machine) laptop preset: 5.8-7.0 / 14.0-15.5, Mirkwood GPU 37.7-41.8 ms; n, laptop full preset: 2.4-3.2 / 3.9-4.7, Bree and Mirkwood GPU 136-139 ms a frame, the GPU is the limit.

## Audit 2026-12-22

The text is out of date: the work it asks for has landed. Evidence in <storage>/topics/ux-review-1221/hud-perf-study.md, the ticket table. What is still open is said there.
