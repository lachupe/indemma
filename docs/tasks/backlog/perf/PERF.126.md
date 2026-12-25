---
id: "PERF.126"
kind: "perf"
status: "done"
priority: "P2"
area: "perf"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "tools/warm_kinds.sh --check prints 0 spatial shader files on no format; a walk kind unseen in 3 walks is gone after the next walk; a start reads and writes no user://warm_kinds.json and logs a drawn-but-not-held kind once with its count", "measurement": "the warm-cache Bree tour compiles no pipeline in play and counts 0 drawn but not held (the track's proof step, coordinator)"}
topic_plan: "docs/plan/shader-track.md"
fast_check: "warm_kinds_smoke, warm_pick_smoke, shader_warmup_smoke, main_thread_writes_smoke"
deep_check: "the coordinator's warm-cache Bree tour against PERF.112's run"
worker_size: "large"
implementers: ["2eb98d2d-f630-56c4-9051-db246642b678", "6046e22c-8cfd-419c-b4c0-1a2dccc455f2", "Shaders track"]
landed: "a8027fccbe12 2026-12-23"
landed_work: "4fc79a2a1eaa"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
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
- If PERF.176 has landed first: render.shader_sources' forbids are folded into render.shader_files (owner shader_catalogue.gd:files) and the row is deleted (PERF.176 review r1 F7; if PERF.126 lands first, PERF.176 folds them).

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

2026-12-17, branch perf/126-unheld-1217 (carries part 1's branch):
- Part 1 done at the source: one owner API, `static func warm_drawn() -> Array[Dictionary]`. The census scans
  `res://src` for scripts with it and asks each; no file is named in the census. `{"piece": Node}` is built, read as
  a catalogue piece and freed; `{"material": M, "on": [...]}` holds M on every format and primitive of the kinds
  whose source (`ShaderWarmup.ON_FIGURES/ON_KITS/ON_WALKED`) or shader file is in `on`. An entry that is neither, or
  an over that pairs with nothing, goes to `census.unread` and warm_kinds_smoke fails.
- Owners answering: cast_ring, room_ceiling (ceiling_art), exit_lines, terrain_dressing (eyes), instance_surround
  (horizon wedges), world_hover (hover_rim), ice_coat, lava_pool, maze_mist, place_envelope_shell (mist_edge_thin),
  palette (cutout), body_marks (spirit), stand_ins, world_terrain (sampled rings). Each piece is made by the same
  function the game uses (sheets, one_sheet, eye_batch, sheet_of, ring_mesh, art_material extracted for that).
- `ShaderWarmup.kinds_of` reads any non-primitive mesh's surface format through RenderingServer (ImmediateMesh of the
  exit lines), not only ArrayMesh.
- terrain_cliff.gdshader deleted: nothing in the game drew it (only frame_cost_probe's alt line, removed).
- Ratchet 17 -> 0. warm_kinds.json regenerated without --walk: 197 kinds (figure 12, catalogue 97, walk 88).

2026-12-17, review fix-first (storage reviews/perf126-1217.md, F3/F4/F8):
- F3: a Minimum start must not hold the load for kinds never drawn there, nor for kinds its place or adapter does not
  need first (the user: "If its minimal setting startup - do just minimal, and keep it this way."; ADR 0410). Two
  causes fixed at the source:
  (a) an over names the narrowest source it rides: palette_cutout is `on` palette.gdshader (6 formats, was 21).
      hover_rim stays on figures and kits (doors, items, figures are hovered), spirit on figures.
  (b) a warm_drawn() entry may carry `"needs"`; the census merges the owners' needs over the shipped table (owners
      win; two owners differing is unread and fails). ice_coat, lava, mist_edge_thin: underground; maze_mist:
      outdoors; world_terrain_sampled: heavy, outdoors. These now warm in the tail.
- The user on the review's 167-vs-94 finding (2026-12-17, verbatim): "Well, if they are needed - warm th3m up". So
  every kind the game draws is still warmed on every scope, Minimum included: (a) drops only pairs of a material with
  formats it is never drawn on; (b) drops nothing, a place-tied or heavy kind still warms, in the tail after the first
  view (ADR 0243) instead of holding the load. hover_rim, spirit and the small owners' kinds (exit_line, cast_ring,
  ceiling_art, eyes, stand_in) are drawn kinds with no place or weight, so they hold the load.
- Minimum split, warm_pick_smoke "a cold start on Minimum, unproven adapter" (held at load / warmed in the tail / left
  out because a Minimum setting turns the feature off / total): main's kinds file 96 / 80 / 72 / 248; a2443dcffd
  167 / 82 / 72 / 321; now 129 / 106 / 72 / 307. The 72 left out are the same rows as on main (features Minimum does
  not draw). warm_kinds.json regenerated: 182 kinds (figure 12, catalogue 82, walk 88). warm_pick_smoke's Minimum
  line now prints this split.
- F4: the dead `#ifdef CLIFF` blocks and the comments naming terrain_cliff are gone from terrain_body.gdshaderinc and
  terrain.gdshader.
- F8: ADR 0271 status (item 3 done by PERF.126) and the shader-track rows updated.
- F7: the unheld ratchet still warns (as decided). F9 for the coordinator: exit_lines_smoke fails with --map=data/map
  on an unbaked fixture ("no edge table ... run the bake"); environment, same on main.

2026-12-17, the user via the coordinator: "I'd say compile them. LET ME IN should for sure allow already logging in
before they finish" (ADR 0419, revises 0243 in part):
- `pick()` returns every drawn kind whose feature is on, twins included, before entry on every scope and preset; the
  held-vs-tail split, `held_and_later`, `start_place`, the place need, `--warm-twins` and the tail's time cap are gone.
  The tail runs only after LET ME IN or on a start proven warm. `heavy` stays: it paces the compile (last, alone).
- The start ladder's light rung (`WARM_LIGHT`) and the device proof are removed; warm words are on / off / forced.
- The census regenerates the owners' rows whole; warm_kinds_smoke checks each owner's row equals its needs.
- Minimum counts (warm_pick_smoke): all at load 235 (93 materials) / left out 2 / total 237. The earlier 307 / 72
  counted the 70 twins twice; the earlier split was 129 held + 106 tail.

## Handoff / resume

Updated: 2026-12-17
Commit: perf/126-unheld-1217 (see the branch head; carries perf/126-held-set-1217)
Implemented: parts 1 (0 unheld files, owner API), 2 (walk expiry, N=3), 3 (no per-machine record, unheld tally)
and ADR 0419 (every drawn kind before entry, no tail split, LET ME IN continues in the background)
Validation: warm_kinds_smoke, warm_pick_smoke, shader_warmup_smoke, main_thread_writes_smoke, lava, maze_mist,
place_envelope and ceilings smokes pass; quick_gate on the branch head
Next action: the load test (PERF.18 hand-over 2026-12-18) reads the unheld count. Follow-up still to file: ShaderMaker, CompileWait pacing, ResourceMemo, RISE.
pacing, ResourceMemo and the tour's RISE lines (start-time pacing, not the held set).
Track: Shaders, docs/plan/shader-track.md (2026-12-17)
Blockers / unverified: a cold start's load now waits for the 106 kinds that were in the tail (LET ME IN lets the
player in meanwhile; not timed on hardware); hover_rim and spirit are held on every format of their sources, a
superset; the ceiling_art piece is a quad, the timber ceiling's own surface format is not checked to match; no walk run
with expiry; with the warm-up off a drawn twin may count as unheld

## Independent review

Reviewer: indemma-reviewer (Claude Opus 5.5), 2026-12-17. Judged SHA: 1a7423ac75. That is the landed commit. Verdict: LAND-WITH-NOTES, after FIX-FIRST. The note asks for a one-line fix or a rewording of ADR 0419 item 5 before landing. Original: <storage>/reviews/perf126-1217.md.

## Step 1 plan 2026-12-22 (Shaders track)

Design attacked by a Fable adviser; final plan <storage>/topics/shaders-1221/step1-plan.md (advice: step1-advice.md). This ticket is hand-over 1a: one ShaderCatalogue from the tree (WarmMaterials' folder list deleted), the gate fails on an unheld file or a stale held set (ratchet file deleted, 0 is the rule), the house owners declare warm_drawn(), every warm-up stage piece drawn faded on Forward+ (W7: a surface made unfaded has no alpha-pass pipelines; render_forward_clustered.cpp:4818-4831) kept only if the cold pass costs under a tenth more, else a fade field on the kind, the land bake's kinds need a RenderingDevice and OpenGL warms only pick()'s kinds (W4). The run-time counter and guard are PERF.18 (hand-over 1b); the contracts on material makers and global pipeline features are hand-over 1c. Limits stated plainly: a new shader's own compile cannot be kept off the render thread in Godot 4.7.2 (material_storage.cpp:2423-2440), only the static rules stop it.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
