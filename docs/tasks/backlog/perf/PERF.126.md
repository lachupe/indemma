---
id: "PERF.126"
kind: "perf"
status: "open"
priority: "P2"
area: "perf"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "tools/warm_kinds.sh --check prints 0 spatial shader files on no format; a walk kind unseen in 3 walks is gone after the next walk; a start reads and writes no user://warm_kinds.json and logs a drawn-but-not-held kind once with its count", "measurement": "the warm-cache Bree tour compiles no pipeline in play and counts 0 drawn but not held (the track's proof step, coordinator)"}
topic_plan: "docs/plan/shader-track.md"
fast_check: "warm_kinds_smoke, warm_pick_smoke, shader_warmup_smoke, main_thread_writes_smoke"
deep_check: "the coordinator's warm-cache Bree tour against PERF.112's run"
implementers: ["2eb98d2d-f630-56c4-9051-db246642b678"]
stage: "gate"
branch: "perf/126-held-set-1217"
assignment: {"session": "2eb98d2d-f630-56c4-9051-db246642b678", "machine": "archalpha", "started": "2026-12-17T14:46:48Z"}
---

# PERF.126 — Warm-up held set: hold the 17 unheld shader files, expire walk kinds, stop the per-machine record feeding
## Goal and scope

Request: the coordinator's review of perf/18-warm-gaps-1216, 2026-12-16 (storage branch-review-1216/review-perf18.md),
follow-up of PERF.18; the user, 2026-12-08 (hardening S10): "the warm-up compiles only what this start needs".
Outcome: the generated held set (`tools/warm_kinds.sh`, ADR 0271) covers every spatial shader the game draws and stays
current without growing forever; the per-machine record stops feeding the warm-up.
- The 17 spatial shader files held on no format (`tests/unheld_kinds_ratchet.json`; the land bake's variants, water,
  stand-in, mists, exit lines, the looks-out views and the rest `tools/warm_kinds.sh` prints): built by their owners in
  the census, or drawn by the walk, so each is held on the formats it is drawn on.
- Walk kinds expire: each walk kind carries the walk that last saw it; one unseen in N walks leaves.
- ADR 0271 item 3: `user://warm_kinds.json` is no longer read or written (read_kinds, note, forget, save_record, the
  record argument of pick/held_and_later); `--warm-record` writes only the walk's file; a kind drawn but not held is one
  log line and a count in the long-frame log, with a ceiling that only falls.
- Re-derive against main what perf/18-warm-gaps had: ShaderMaker (the warm-up's shaders made off the main thread),
  CompileWait pacing (a pool's worth in flight), ResourceMemo, the tour's RISE lines.
Depends on: PERF.18 (perf/18-warm-gaps-1216)
Constraints: ADR 0271, ADR 0243 as revised, FIX.996 S10 (`ShaderWarmup.pick()`); no main-thread pause.

Fact and owner: start.held_kinds (src/runtime/render/shader_warmup.gd:pick); render.shader_files.

## Acceptance

- `tools/warm_kinds.sh` prints 0 spatial shader files held on no format; the ratchet's ceiling is 0.
- A walk kind no walk has seen for N walks is gone from the held set at the next run.
- No start reads or writes `user://warm_kinds.json`; a kind drawn but not held is logged once and counted.
- The warm-cache Bree tour compiles no pipeline in play (PERF.18's acceptance).

## Validation

warm_kinds_smoke, warm_pick_smoke, shader_warmup_smoke; the coordinator's warm-cache Bree tour against PERF.112's run.

## Decisions and evidence

Filed 2026-12-16 from the review of perf/18-warm-gaps-1216 (LAND-WITH-NOTES, notes 2 and 3).

2026-12-17, branch perf/126-held-set-1217:
- ADR 0271 item 3 done: `ShaderWarmup` reads only the shipped list; the per-machine record (read_kinds' user file,
  forget, save_record, RECORD_MOST, the record argument of pick/held_and_later) is gone. `--warm-record` writes only
  `user://warm_walk.json` (save_walk, `met`). A kind drawn but not held prints one line with the run's count and sets
  the `unheld_kinds` tally that FrameBudget writes into each long-frame line; long_frames_probe's new_kinds counts it.
- N = 3: the walk is headless with a random crowd and effects, so one walk can miss a live kind; three misses in a row
  is strong evidence it is gone and keeps the set bounded. Each walk kind carries "w" (the walk that last saw it), the
  file carries "walks"; warm_kinds.gd with --walk counts one more walk, re-stamps what it saw and leaves out kinds with
  walks - w >= 3 ("unseen in 3 walks, left out"). Unmakeable kinds still leave at once. warm_kinds.json regenerated in
  the new form (version 3, walks 0); no walk run on this branch (workers do not run tours).
- Shaders made in code (CODE kinds) are not counted as unheld: they cannot be held (FEAT.154).
- Part 1 (the 17 shader files held on no format) is not reached on this branch: each needs its owner built in the
  census or a walk that draws it. The ratchet stays 17. Follow-up: the owners list in Handoff.
- Part 4 (ShaderMaker, CompileWait pacing, ResourceMemo, the tour's RISE lines) is a separate problem (start-time
  pacing, not the held set): deferred to a follow-up ticket for the coordinator to file.

## Handoff / resume

Updated: 2026-12-17
Commit: perf/126-held-set-1217 (see the branch head)
Implemented: parts 2 (walk expiry, N=3) and 3 (no per-machine record, unheld log line and tally)
Validation: warm_kinds_smoke, warm_pick_smoke, shader_warmup_smoke, main_thread_writes_smoke, warmup_default_smoke,
start_ladder_smoke, subviewport_jobs_smoke, tangents_smoke pass
Next action: part 1, the 17 unheld files, owners: cast_ring, ceiling_art, exit lines, eyes, horizon wedges, hover_rim,
ice_coat, lava, maze_mist, mist_edge_thin, palette_cutout, spirit, stand_in, terrain_cliff, world_terrain_sampled;
then the ratchet falls to what is reached. Part 4 as its own ticket.
Track: Shaders, docs/plan/shader-track.md (2026-12-17)
Blockers / unverified: no walk run with expiry; twins are only taken when begin() runs, so with the warm-up off a
drawn twin may count as unheld; the Bree tour's unheld count is the coordinator's proof step
