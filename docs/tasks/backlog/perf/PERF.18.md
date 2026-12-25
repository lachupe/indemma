---
id: "PERF.18"
kind: "perf"
status: "open"
priority: "P1"
area: "perf"
renamed_from: ["FEAT.346"]
owner: "fbdd83b1-4529-51e6-b165-46e239402316"
worker_size: "medium"
verification: {"measurement": "the warm-cache Bree tour after the start: DRAW pipeline compiles 0, SURFACE rises no waiting piece explains 0 in long frames, before and after (the counter of step1-plan 1b item 1)"}
topic_plan: "docs/plan/shader-track.md"
fast_check: "the counter's smoke and shader_warmup_smoke (the fixer names the new smoke)"
deep_check: "the warm-cache Bree tour on the test machine (the release check rule, item 5), then the laptop batch"
landed: "33a40aa45e51 2026-12-23"
implementers: ["6046e22c-8cfd-419c-b4c0-1a2dccc455f2", "Shader", "Shaders track", "a0f3e61f-8aa3-52d3-afe6-f36ffda03312", "fbdd83b1-4529-51e6-b165-46e239402316", "mume-14"]
stage: "in-progress"
branch: "perf/18-fade-over-houses-1225"
worktree: "mume3d-fade-houses"
assignment: {"session": "fbdd83b1-4529-51e6-b165-46e239402316", "name": "fbdd83b1-4529-51e6-b165-46e239402316", "machine": "archalpha", "worktree": "mume3d-fade-houses", "branch": "perf/18-fade-over-houses-1225", "started": "2026-12-25T00:50:35Z"}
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
Next action: read the load test results (hand-over 2026-12-18 below); 0 drawn-but-not-held and no compile in play closes this ticket, else name the gaps.
Track: Shaders, docs/plan/shader-track.md (2026-12-17)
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

## Current work 2026-12-15

The held set changed in `d46b1dad68` and `8d093aa866`. Compare the older `perf/18-warm-gaps` work against those changes before taking it up. The warm-cache tour must still account for every compile in play.

## Branch review 2026-12-16

Branch origin/perf/18-warm-gaps (reviewed 2026-12-16): the biggest item: 29 WIP commits / 104 files: held set generated from the catalogues (tools/warm_kinds.sh, data/render/warm_kinds.json, ADR 0271), warm-up paced by CompileWait markers and made off the main thread (ShaderMaker), spatial shaders moved to files with a ratchet on Shader.new(), ResourceMemo, tour/RISE measuring tools, first timing windows. Not on main; docs/plan/hardening-old-gpus-draft.md S10 (the user 2026-12-08) and its line 616 rely on this ticket's tour. Left: resume it as the base of hardening S10, only with an owner: re-merge main in one sitting (31 conflicts; the shader move and facts rows are the bulk), regenerate warm_kinds.json, then one proof tour. If nobody takes S10 soon, copy ADR 0271 and the ticket's timing tables to main and park the branch.

## Slice 2026-12-16 (perf/18-warm-gaps-1216): every shader a file, the held set generated

Ported from `perf/18-warm-gaps` onto main's files (not merged). Done:
- Every spatial shader is a file: the cast ring, the exit lines (`exit_line`, `exit_line_through`), the maze and place
  mists (`mist.gdshaderinc`, `maze_mist`, `mist_edge_thin`), the tufts (`tuft`, `TUFT_SINK` in the palette's include) and
  the looks-out views (`horizon_wedge`, `horizon_relief_wedge`, `WEDGE_CLIP`). `Shader.new()` is forbidden under `src/`
  (facts row `render.shader_files`, none known). A `code:` kind can no longer be drawn.
- `data/render/warm_kinds.json` is written by `tools/warm_kinds.sh` (figures, catalogues, and the walk with `--walk`;
  a walk adds, a kind leaves when it can no longer be made); `tests/warm_kinds_smoke.gd` fails when it is stale.
  122 kinds (figure 12, catalogue 22, walk 88) against 86; the deleted land shader's kind and need and the code
  kind left out. 17 spatial shader files are still held on no format, a ceiling in `tests/unheld_kinds_ratchet.json`.
- ADR 0271 brought onto main (items 1 and 2 done).

Left: ADR 0271 item 3 (the per-machine record stops feeding; "drawn but not held" log line and count); the 17 files
held on no format (LandBake's variants, water, stand-in, the mists, exit lines, looks-out views: the headless walk
does not draw them); ShaderMaker (shaders made off the main thread), CompileWait pacing, ResourceMemo and the tour's
RISE lines, to be re-derived against main. Proof: the coordinator's warm-cache Bree tour against main before this
branch (PERF.112's Bree tail run, 784a5e0c) — fewer "additional" kinds in its observations and no compile in play.

Review round 2026-12-16 (LAND-WITH-NOTES): the water shaders' kinds carry the Water setting (SSR ones off on "plain",
plain ones off on "low"/"high"); warm_kinds_smoke and the 17-file ceiling warn instead of failing, and quick_gate runs
warm_kinds_smoke when a model, kit, weapon or render file changes and prints "WARN warm_kinds: ... run
tools/warm_kinds.sh". The rest of the review's notes: PERF.126.

### 2026-12-18 hand-over (mume-59)

Landed on main by 0d0c5365d3: PERF.126 + PERF.133 (ADR 0419, 0420), the hidden LET ME IN (ADR 0429), the LandBake wait line, start_pick_smoke fix. Running: the cold load test, <storage>/perf/loadtest-1218/ (job loadtest1218, started 2026-12-18 ~13:00 on the test machine, main 0d0c5365d3: cold perf_tour Forward+ minimum/laptop/full, Mobile minimum; script <storage>/perf/loadtest-1218.sh). Read per run: warm-up time before entry, worst frame in play, `LandBake: waited X ms ...; its shader variants compiled in Y ms`, the drawn-but-not-held count (goal 0). Numbers go here and into docs/plan/shader-track.md. The laptop (Mobile, iGPU) needs the same check.

### 2026-12-18 load test result (loadtest1218, main 0d0c5365d3, <storage>/perf/loadtest-1218)

Cold, the test machine busy (load average about 24, swap 1.5-3.4 GB), so times are not comparable with 2026-12-17's.
- Forward+ laptop: 236 of 236 kinds, 831 pipelines in 255 s, longest frame 2.6 s; LandBake waited 12.4 s, own 17.0 s; 1 drawn but not held.
- Forward+ full: 914 pipelines in 173 s, longest frame 1.2 s; LandBake waited 7.3 s, own 7.1 s; 1 drawn but not held.
- Mobile minimum: 744 pipelines in 149 s, longest frame 1.4 s; 0 drawn but not held.
- Forward+ minimum: no warm-up line in its logs (the probe finished, Godot hung at exit and was killed); re-run.
Next: name the 1 kind drawn but not held on Forward+ (godot.log of tour-fp-laptop), re-run minimum and all presets on a quiet machine.

### 2026-12-18 the kind drawn but not held (laptop Performance session, takes over the Shaders track)

Both Forward+ runs (laptop, full) name the same one: `res://src/shared/world/shaders/world_terrain_bake.gdshader#23#3#0`
(the LAND_BAKE variant, PlaneMesh format, triangles, not instanced). It is not in data/render/warm_kinds.json: LandBake
compiles its own variants (warm_step: a hidden PlaneMesh with the bake shader, StartLadder LAND_VARIANTS) and its five
pass viewports (LandBind.pass_viewport, own world, transparent, no MSAA) draw the same material. ShaderWarmup only knows
the shipped set, so the piece LandBake adds while pipelines rise is counted unheld. Open question for the fix: is it only
a count gap (LandBake already holds it before entry; then ShaderWarmup must know the kinds other owners warm), or does
the pass viewport's framebuffer (transparent, no MSAA) need its own pipeline that the hidden warm piece in the main
viewport does not compile (then LandBake's warm piece belongs in a pass viewport)? The bake's own-time (7-17 s) says
read the second first. Mobile shows 0: no rise coincided there, not proof.
Next: the fix above on a branch; re-run Forward+ minimum and all presets on a quiet test machine; the laptop's Mobile run.

### 2026-12-18 laptop: a 49 s draw stall during the start's loading (PERF.153 run, Mobile, Intel ARL iGPU)

The user: "It feels like one shader compilation stalls the whole UI for quite some time ... On my machine the stall was
like 15 seconds i think". frames.1.jsonl (user log), frame 157 at 13:35:40 UTC: frame 49,151 ms, draw 49,025 ms, work
127 ms, gpu 3.7 ms, main thread blocked 48,851 ms in futex_do_wait (waiting on another thread, not the GPU or disk),
mode filling, in the start's own loading: the user had not entered or clicked anything ("Shader loaded before I entered
the map or clicked on anything, in the normal loading"); frame 153 (step.land 809 ms) is the start's land, frame 155 a 1.2 s draw wait.
render.shader_warmup still worked at frame 127, before the step. Reading: the draw waited on pipeline compiles that the
warm-up had not finished (or a kind it does not hold), queued behind other compile work. Run: perf/main-thread-pcores-1218
@ 4fd80bbcb1 (main thread pinned to P cores 0-3, workers all cores); <storage>/perf/pcores-1218/run5-stdout.log.
Next: name the kinds compiled in that frame (CompileWait / drawn-but-not-held lines), check whether entry came before
the warm-up's hold finished (ADR 0419), and repeat once with INDEMMA_MAIN_CORE=0 to rule the pin out. Goal: no draw ever waits on a compile on the main
thread (macOS shows the beachball after about 2 s without events).

### 2026-12-18 laptop, second run (warm shader cache): a cave entry stalls 6 s on an unheld kind

The user: "Entering a cave instance takes like 5 seconds too". Frame 3606 (13:46:02 UTC): 5,953 ms, draw 5,791 ms, main
thread blocked 5,815 ms, held only 191 ms (not the arrival hold). The run's only unheld kinds:
`world_terrain_bake.gdshader#23#3#0` (again) and `cave_shell_top.gdshader#463#3#0`, the second at the cave entry. So
the held set misses at least two owners' kinds (PERF.126's owner declarations: LandBake's bake pass, the cave shell's
top in format 463), and a miss costs a multi-second freeze on the laptop iGPU. The user's "going outdoors, the first
frame takes like 5 seconds" is a different thing: frames 3463-3467 (about 4 s) are the arrival hold (held 300-970 ms
a frame) plus work (side_draw.near 825 ms, fill.retire 406 ms, body_room 404 ms), no compile.
Next: make both owners declare these kinds (and a census that fails on any unheld kind in the walk), then the laptop
walk again. Evidence: <storage>/perf/pcores-1218/run6-stdout.log, frames.jsonl of the user's log folder.

### 2026-12-19 the room.attach freezes (833-923 ms, rooms 1 and 284): a data-shaped floor format the owner misses

From arch's overnight trace (<storage>/perf/laptop-trace-1219, gpu-wall-analysis.md): single rooms compiled unheld
surface pipelines in room.attach. warm_kinds.json on main 090bf57072 holds terrain_land.gdshader on formats 7 and 39
only, terrain.gdshader on 7, 23 and 39. RoomAttach.warm_drawn (src/runtime/rooms/room_attach.gd) declares both ground
shaders on two made shapes: GroundProducer.flat_arrays (format 7) and relief_arrays with shades (39). Rooms also take
whole floor batches decoded from the shipped room_tiles.bin (RoomFill.ground_sink -> _waiting_sink -> make_floor;
TileStore.batch_arrays adds TEX_UV with HAS_UV, TEX_UV2 with HAS_UV2), so a floor with UVs (23) is drawn but never
declared for the land shader. Fix (as CaveShellDraw.warm_drawn, PERF.18 2026-12-18): RoomAttach.warm_drawn reads the
shipped room_tiles.bin and declares both KEYED_SHADERS on every distinct ground-batch shape through the same decoder
and GpuReadback.add_shown; then tools/warm_kinds.sh. Not done yet (laptop session, measurement night).

### 2026-12-19 correction: the room.attach freezes are not a shader gap

Withdrawn: the "data-shaped floor format" note above. Declaring every floor shape in the shipped room_tiles.bin
(branch perf/floor-warm-kinds-1219, not handed over) adds 5 kinds but no terrain_land format 23, and every run of
2026-12-19 reports 0 kinds drawn but not held (the three laptop tours and arch's overnight trace). The freezes are
main-thread CPU work for one room: room.attach 923 ms on room 1 (the main thread ran 978 ms, blocked 3 ms) and 833 ms on
room 284; room.shell 3,193 ms and 1,145 ms on room 1 in the laptop tours. Room 1 is Kizdin Crafts (the Blue Mountains,
CITY, where offline characters start); room 284 The Nan Duin (the Lhun Valley, WATER). Next: profile that room's build
(what room.shell and room.attach do for it), not the warm-up.

2026-12-19 evening: the room.attach freezes in the user's own laptop runs had a setting as their cause (found by the
arch Performance session): the user's renderer.cfg held warm_up="off" (since 12-16, likely an older safe-start rung),
which ShaderWarmup.decided() obeys, so the warm-up was skipped and rooms compiled their pipelines in play. With the
user's yes it is now warm_up="on" (backup <storage>/perf/renderer.cfg.before-warmup-1219 on the edit machine). The
off-screen tours run with their own settings (warm-up on): 0 unheld kinds there. Next: the user's next laptop start
confirms; perf/143-shared-materials-1219 makes a skipped warm-up show in the log.

## Note 2026-12-22

2026-12-22 18:02 lead: step 1b-i (step1-plan items 1, 4, 5, 7: the counter, Mobile's sticky views, the tour's warm rule, the canvas warm-up) READY @ 33a40aa45e on perf/18-counter-1222 (on PERF.190 adcb004d3e, PERF.126 46e03efc1f). Reviews: r1 a289a69a (Opus high) and r2 a7dc4486 (Opus xhigh, fresh) both LAND after two fix rounds (explained = the warm-up only until 1b-ii's guard; an RD gpu tour whose counter never ran is red as unmeasured; per-frame read and wiring tested; long frame = FrameBudget.long_frame_usec(), now static). Files: <storage>/topics/shaders-1221/18-review-r1.md, 18-review-r2.md, 18-notes.md. Not run in Godot. For 1b-ii: the counter starts only with a begun warm-up (decide), the TOUR_WARM field list in world-streaming.md lacks draw_ms/surface_ms, facts.json render.first_draws drawn_check says 'before the pass' (before the first kind), F3 DRAW in the warm tail to watch on the GPU tour; MODELS_LATE drop is FIX.1523.

## Verification 2026-12-23: failed

The landing 76c289aa2671 names it in a `Fixes:` trailer, but its rooms (284) printed the same before and after the package (tools/room_changes.py show PERF.18): an unchanged room cannot pass, so it is open again.

## Note 2026-12-23

2026-12-23: in land/shaders-nobake-1223 @ 24950b19b045ca0068cf96bba6973af3fcba9dbd (PLEASE LAND sent, gate 9 of 9). Ticket stays open: PERF.18 needs its GPU batch (18b-run.md); PERF.186 needs ns per pixel and the user's look. The user: 'Land everything you have', so the change lands before the pictures.

## Note 2026-12-23

Landed on main 4b3e586670, 2026-12-23. Ticket stays open: PERF.18 for its GPU batch and guard; PERF.186 for ns per pixel and the user's look.

## Note 2026-12-23

The user, 2026-12-23 about 14:05, relayed by Performance: 'Pull in the shader session, it seems we still lack proper shader pre-compilation'. Laptop (Intel ARL, Mobile, main 0206afb274): first cold start stopped at the 300 s cap with 144 of 287 kinds shown, then 16 SURFACE compiles in play; second start 287 of 287, none, specializations 246 to 521 while walking; terrain_land 67 s wall, 189 s CPU, +750 MB for 5 pipelines. Split agreed: Performance times the versions, Shaders owns the fix in terrain_body.gdshaderinc and the warm-up's gaps.

## Note 2026-12-23

The user, 2026-12-23 about 14:40, verbatim: 'We have to make sure issues like todays test do not happen anymore, when I had to recompile shaders during play'. This is the acceptance now: after the world opens, no shader the picture waits for is compiled in play, on a cold start too.

## Note 2026-12-23

Read 2026-12-23, after FIX.1560 (no flat cap; opens after 300 s without progress) these ways into play before the set is compiled remain: (1) shader_warmup.gd VIEW_CAP_MS 120 s: a batch's wait and the first view's hold go on although compiles still run; hit at 13:33:02, 13:35:12 and 13:49:27 on the laptop today; (2) SET_CAP_MS 300 s without a shown kind or finished pipeline: terrain alone took 167 s on that chip with little else running; (3) LandBake WARM_CAP_MS 300 s; (4) a kind that is not in the list is only counted in play, nothing holds it back. Work: branch perf/18-no-early-open-1223 on FIX.1560's branch.

## Note 2026-12-23

The user, 2026-12-23, verbatim, relayed by Performance: 'Are we sure we know how to get all shaders warmed-up and most importantly compiled? This is probably the main performance driver now.' Answer so far: NOT proven; one laptop walk with 287 of 287 kinds and 0 SURFACE. Proof owned here: a tour through every kind of place with 0 SURFACE and 0 DRAW in play, plus what the specializations cost (222 after loading, 521 at the walk's end).

## Note 2026-12-23

Specializations, read 2026-12-23 (storage topics/shaders-1221/specializations.md): no frame waits for them by design, no pause of 250 ms or more in the laptop's logs is theirs; 25 to 250 ms is open until frames.jsonl of the 13:46 start is read. Candidate clean-ups, need a pixel compare: lantern_spot outside Compatibility lights nothing but makes a one-spot version of every object near the character; fog switch at density 0. Open risk: the save of the whole pipeline cache under the drawing lock.

## Note 2026-12-23

Correction 2026-12-23: the laptop's frames.history.jsonl shows long frames beside specialization rises: 812-842 s rises 29, 52, 6, 78 with 7, 20, 12, 16 frames of 100 ms and more and draw p99 up to 265 ms; 732-772 s no rise and 5, 0, 1, 0, 1. Not a proof of cause: 712 s and 782 s rose by 39 and 57 with 2 and 1 such frames, and new places loaded at the same time.

## Note 2026-12-23: the failed verification above is void

FIX.1571: the room check counted landings that baked nothing, so 'Verification 2026-12-23: failed' says nothing about this ticket.

## The user's goals, 2026-12-23

Direct, verbatim: "So there are two goals A) find a way to pre-compile all shader before normal player logs into the game. B) review and simplify all heavy shader." Also: "We have to make sure issues like todays test do not happen anymore, when I had to recompile shaders during play".

- A: perf/18-no-early-open-1223 @ fd25cfbe8e (gate 17 of 17, holds the every-place tour); lands after one real cold tour. Open question to the user: whether every way into MUME waits (typed play, MMapper's login, text clients).
- B: perf/18-water-floor-split-1223 @ 779e5bad9e, in review; then PERF.181, PERF.193, PERF.194, each with pictures for the user's look.

## The user's answer, 2026-12-23: every way into MUME waits

Asked: "should every way into MUME wait until the shaders are ready, including typing play NAME, MMapper's login and powwow? I recommend yes." The user, verbatim: "For now, yes". Told to the user with it: one gate at the connection itself, progress shown, offline play stays open, a start that is known to be ready is not held. It ends the exception of ADR 0478 item 11 (typed `play NAME`, MMapper's own login). Reading: storage topics/shaders-1221/login-hold.md. Branch perf/18-login-waits-1223, on perf/18-no-early-open-1223.

## Left when closed 2026-12-25

Closed on the user's word. Not done: the cold tour still counted 6 compiles that can hold a frame (loot picture and name; rows added since, no new tour yet) and 244 background ones; the laptop cold run was not made.
