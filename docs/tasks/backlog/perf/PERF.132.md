---
id: "PERF.132"
kind: "perf"
status: "done"
priority: "P1"
area: "perf"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "A cold start shows Let me in on the loading panel; pressed, the world opens; switching SSAO on in play shows the compiling note and no long frame; SDFGI says after a restart"}
topic_plan: "self"
fast_check: "tests/graphics_settings_smoke.gd tests/lighting_smoke.gd tests/shader_warmup_smoke.gd"
deep_check: "tools/feature_probe.gd --at=feature_warm on the GPU"
implementers: ["2eb98d2d-f630-56c4-9051-db246642b678"]
landed: "f1de3e2ca282 2026-12-18"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# PERF.132 — Shaders compiled for every graphics feature the player has on, and again on Apply; a LET ME IN button while they compile
## Goal and scope

Request: the user, 2026-12-16 (verbatim): "So, we've found out that not all shaders are precompiled during loading
phase. We nee to find out which shaders are in use and pre-compile all of them. Considering possible live graphics
change this becomes even more challenging." Then: "Shall we add a "LET ME IN" button, which allows user to play while
shaders still compile? Otherwise - do it!" Then: "And possibly in case minimal setting start up - we do not need all
the max, ultra settings..." and "On weak hardware all this ultra features will result in all possible shaders being
compiled, which takes minutes".

Outcome:
1. Measure which Game > Graphics rows make the renderer compile pipelines when changed in play (probe on a warm start:
   toggle each row, read the Surface/Draw/Specialization counters).
2. The warm-up's scope follows the machine, decided at the first start and kept. Godot learns screen-wide features
   when it first meets them and precompiles only meshes made afterwards (normal-roughness buffer for
   SSAO/SSR/SSIL/SDFGI/VoxelGI, SDFGI, motion vectors for TAA/FSR2, separate specular, MSAA level, 16/32-bit shadows,
   omni shadow mode, reflection probes, lightmaps), so the warm-up's own view shows the features of its scope first.
   Three scopes, from the preset the start pick (`StartPick`) chose for the machine at its first start, kept on later
   starts:
   - `minimum` start: the minimal scope, the features of the minimum preset only.
   - `laptop` start: the laptop scope, the features of the laptop and balanced presets (decided by Opus 2026-12-16:
     a laptop owner may step up one preset; the full pack's ultra features stay out).
   - `balanced` or `full` start (a desktop like the test machine): the full pack, every feature any Graphics row can
     switch on, so a later change compiles nothing.
   A feature outside the scope switched on later compiles on Apply (outcome 3).
   The user, 2026-12-16 (verbatim): "No, i do not mean only the setting he starts with. May be the first time we
   should check. If its minimal setting startup - do just minimal, and keep it this way. If its something like arch
   our around that - compile the full pack." Then: "May be we need minimal, laptop and the rest".
3. On Apply in Game > Graphics, a row that changes pipelines runs the warm-up again for what it adds, behind an
   "Applying… compiling shaders N/M" note in the dialog. Rows too costly for that (MSAA level; one level is all the
   engine tracks) say "applies after restart".
4. A LET ME IN button on the loading panel while the held warm-up runs: pressed, the hold ends, the rest of the kinds
   go to the tail (as on a stamped warm start, ADR 0242) and the player may see stutters until it finishes.
   Decided by Opus 2026-12-16: yes, as the user proposed; it is the same path a warm start already takes.

Boundary (review 2026-12-16, finding 3): outcome 2 and 3 cover the engine's lighting features only (SSAO, SSR,
SSIL, SDFGI); the rows that swap shaders (water, clouds, atmosphere, land detail) are PERF.133. Acceptance's "any
Graphics row" reads: any lighting row.
Excluded: the kinds the warm-up misses (PERF.18 owns those: the generated held set, ADR 0271), the shader baker
(on in every export preset; PERF.39 measures it).

Depends on: PERF.18 (held set, landed slice 2026-12-16)
Constraints: ADR 0242 (stamp, warm start holds nothing), ADR 0243 (held set and tail), ADR 0271 (held set generated);
no main-thread pause allowance (the user 12-09).

Fact and owner: the warm-up's scope (minimal, laptop or full) is decided once from the preset `StartPick` chose and stored with the
graphics settings; the features of a scope come from `GraphicsSettings`, no second copy. new: render.warm_features

## Acceptance

- A table in this ticket: each Graphics row, pipelines compiled when switched on in play, before and after.
- A `minimum` or `laptop` cold start: only its scope's features compiled (no ultra features), and the scope kept on
  later starts.
- A `balanced` or `full` cold start: the full pack compiled; switching any lighting row in play compiles nothing
  (SDFGI: at the next start). The shader-swapping rows: PERF.133.
- Switching SSAO, SSR, SSIL or SDFGI on in play: no Surface or Draw compile after Apply closes; the dialog shows its
  compiling note meanwhile.
- MSAA and shadow precision rows marked "applies after restart" if the probe shows they compile everything.
- LET ME IN visible on the loading panel only while the held warm-up runs; pressing it opens the world at once.

## Validation

Probe: `tools/pipeline_probe.gd` extended to toggle each Graphics row on a warm start (arch, Forward+, one Godot).
Cold-start time per preset before and after. Quick gate. A picture of the loading panel with LET ME IN and the
dialog's Applying note.

## Decisions and evidence

Research 2026-12-16: Godot's guide "Reducing stutter from shader (pipeline) compilations" (4.7): features are tracked
"as they're encountered for the first time"; "changing any of these features during gameplay will result in immediate
stutters"; advice: change them from configuration screens with loading screens; warm by rendering a simple scene in a
SubViewport outside the window. Debugger counters: Surface (first frame in tree), Draw ("should never happen"),
Specialization (background, harmless), Canvas (2D, no precompilation). The shader baker speeds the first start only.
Other games: most hold a "Compiling shaders" screen; some (Horizon Zero Dawn) compile in the menu and let the player
skip, with stutters after. Unreal skips the draw until the pipeline is ready; Godot waits instead.

### Probe 2026-12-16: what each feature compiles (outcome 1)

`tools/feature_probe.gd` (one Godot a feature, empty caches, the test machine: RTX 3060 Ti, Forward+; one box per warm
material of `WarmMaterials.all()`, a sun and an omni light with shadows). Logs: `<storage>/tmp/feature-probe-1216/`.
Switched on in play, after the scene's 131 base pipelines were through:

| Feature | Surface | Draw | Longest frame | Note |
|---|---|---|---|---|
| SSAO | 30 | 0 | 8.1 s | the normal-roughness group: one of SSAO, SSR, SSIL compiles it for all three |
| SSR | 30 | 0 | 8.6 s | same group |
| SSIL | 30 | 0 | 9.9 s | same group |
| SDFGI | 90 | 0 | 24.2 s | the group's 30 and 60 of its own |
| TAA | 50 | 0 | 30.1 s | motion vectors; the game has no TAA row |
| FSR2 | 50 | 0 | 29.8 s | motion vectors; the game has no FSR2 row |
| MSAA 2x / 4x | 0 | 77 | 0.1 s | Draw compiles, also with MSAA on from the start: the viewport's MSAA is never precompiled (the engine follows the project setting); the game sets no MSAA |
| glow, volumetric fog, FXAA, debanding, 16-bit shadow atlas, shadows off | 0 | 0 | under 0.1 s | free |

Switching a feature off and on again compiles nothing; meshes made after it compile it with the rest (0 more).
On from the start, the same scene's cold compile: none 131 pipelines (31.8 s), SSAO 161 (37.1 s), SDFGI 221 (54.7 s),
TAA 181 (37.4 s). So the scopes, by the game's rows (Lighting: ssao, ssr, ssil, sdfgi):
- minimum: the features its settings have on (none of the four);
- laptop: the normal-roughness group (+30 pipelines here, about +20 %), no SDFGI;
- full: the group and SDFGI (+90, about +70 %).
The rows that swap shaders (water, clouds, atmosphere, land) are kinds, not features: their scope is the same split
over `warm_kinds.json`'s setting-tagged kinds (PERF.18's water tags).

### Design from the probes (Opus, 2026-12-16)

- A side view whose camera has a feature in its own environment registers that feature: a main view switching it on
  afterwards compiles nothing (SSAO 2.6 ms, SDFGI 34 ms against 8.1 s and 24.2 s). So the warm-up's own view carries
  the scope's features (`ShaderWarmup.feature_groups`, from `StartupWatch.warm_groups()`: the scope's groups and the
  ones the current lighting has on, Forward+ only).
- In play (outcome 3), `FeatureWarm` makes a blind side view (cull mask 0) with the new feature: the engine queues the
  existing surfaces' pipelines on the worker threads without a long frame, and `CompileWait` waits for them; the main
  view keeps the feature off meanwhile (`MapLighting.refresh_lighting()`: everything else applies at once), then it
  switches on. GPU run: SSAO 36 s in the background, worst frame 27.5 ms, then on in 9 ms. The wait is longer than the
  compile (CompileWait's settle): tuning left.
- SDFGI cannot be done so: its own compute pipelines compile at its first frame (13.5 s in FeatureWarm's view). So
  SDFGI switched on in play says "takes effect after a restart" and the next start's warm-up compiles it under the
  loading panel (`FeatureWarm.AT_START_ONLY`).
- Scope: `GraphicsSettings.warm_scope()` stores `warm_scope` at the first start from that start's preset (minimum,
  laptop; balanced and full give full; custom by its lighting rows) and keeps it.
- The game has no MSAA, TAA or FSR2 row, so no "applies after restart" row is needed for them now.

### Review findings fixed (2026-12-16)

The independent review (records branch review/perf-132-1216, HOLD) and what changed:
1. LET ME IN in the first view's hold now opens it at once: HOLD and its marker go straight to OPEN, Hold.HIDDEN's
   steps end at the next frame; test: a held cold view opens within a few frames.
2. The Graphics dialog's lighting rows say "Compiling shaders · N s; switches on when ready" (a 1 s timer) or
   "Switches on after a restart" for SDFGI, besides the flash (`MapLighting.feature_notes()`). N is seconds: the
   engine does not report how many pipelines are done.
3. Boundary written above; PERF.133 filed.
4. `let_in()` finishes the set's CompileWait.
5. Pieces on the stage carry their kind; `let_in()` puts them in the tail too; test: no kind dropped.
6. lighting_smoke's check now requires the FeatureWarm path on Forward+ and the dialog's note.


### Laptop run 2026-12-17 (evidence)

The user, 2026-12-17, about this laptop run: "Basically it was lagging a lot, still. Took some 10-20 seconds untol every detail loaded. Froze quite a bit".
Report: storage/perf/laptop-run-2026-12-17-2123.md (laptop, main 65f370d5d1, Godot 4.7.2, Intel ARL iGPU, render scale 0.7, BALANCED power mode, ~10 fps, GPU-bound: gpu p50 88 ms, frame p50 98 / p99 639).
the one 43 376 ms frame (131: draw 42 981 ms, main thread blocked 43 159 ms on futex) and frames 126 (2460 ms, draw 2094) look like pipeline or shader compiles; the graphics stage ran 49.9 s. Run with warm-up default (hold=hidden, chunk=64). Check this frame's draw time after the fix on the laptop.

## Handoff / resume

Updated: 2026-12-16 CET
Commit: perf/132-let-me-in
Implemented: outcomes 1-4 on perf/132-let-me-in (probe, scopes, FeatureWarm on Apply, SDFGI after restart, LET ME IN)
Validation: shader_warmup_smoke 92, graphics_settings_smoke 626, lighting_smoke 362 checks green; GPU probe runs in <storage>/tmp/feature-probe-1216/
Next action: the load test (PERF.18 hand-over 2026-12-18): cold-start time per preset without LET ME IN (ADR 0429).
Blockers / unverified: none

### Review 2026-12-16 (claude-opus, independent; branch @ 2e57a46dab): HOLD

ticket_review.py prepare refused (stage gate, not live): verdicts recorded here; apply them with the tool after landing.

- 1. [medium] LET ME IN during the first-view hold does not open the world at once. shader_warmup.gd _advance Stage.HOLD (~line 1534): let_in_pressed leads to _mark(Stage.OPEN, 2, true) (settle wait for the view's pipelines, up to VIEW_CAP_MS), and Hold.HIDDEN then goes through Stage.STEP (far-plane stepping, no let_in check). offers_let_in() goes false at once (button hides) while 3D stays off / masked. Test covers only the set-stage press.
- 2. [medium] Outcome 3 / acceptance "the dialog shows its compiling note meanwhile": implemented as one HUD flash (map_lighting.gd refresh_lighting said.emit -> main_menu.gd ports.ui.flash), not a note in the Graphics dialog, no N/M, not shown for the ~36 s the compile takes. Needs the user's look or a decision.
- 3. [medium] Acceptance "balanced/full start: switching ANY Graphics row in play compiles nothing": only the four lighting rows (SSAO/SSR/SSIL/SDFGI) are scoped. The ticket's own probe note says water/clouds/atmosphere/land rows are setting-tagged kinds whose scope is "the same split over warm_kinds.json"; the diff does not touch kind selection by scope (ShaderWarmup.live_settings/feature_on unchanged). Unproven/not done; needs an explicit boundary.
- 4. [low] let_in() during Stage.MARK leaves the set's CompileWait begun (shader_warmup.gd let_in ~1751 -> _end_set; _wait never finish()ed); the tail's first MARK then reads the stale wait (`not _wait.begun()` false) and can pass early. Same pre-existing hazard on the SET_CAP path. Fix: _wait.finish() in let_in.
- 5. [low] let_in() pressed during ATTACH/REVEAL: kinds already popped into _batch/_showing are not added to the tail (their pipelines were asked at bind, so likely compiled anyway). The test asserts tail_kinds > 0, not tail_kinds == what was left, so a lost kind would not fail it (tests/shader_warmup_smoke.gd ~515).
- 6. [low] tests/lighting_smoke.gd ~756: the PERF.132 check is `not pending or (...)`: if refresh_lighting regressed to applying SSAO directly (no FeatureWarm), pending is false and the check passes. Ran: 362 green, log shows "FeatureWarm: ambient occlusion and reflections compiled in 1510 ms", so the path is exercised today but not guarded.
- 7. [info] Ran lighting_smoke (362 ok) and shader_warmup_smoke (92 ok, "LET ME IN; 34 kinds go to the tail") on 2e57a46dab. No comments or absolute paths added; facts row render.warm_features present with drawn_check. Mobile/Compatibility: lighting_for forces ssao/ssr/ssil/sdfgi off when method != forward_plus, so groups_of is empty and FeatureWarm never starts; warm_groups returns [] off Forward+. Scope decided in begin_warmup after RendererChoice.check_at_start -> StartPick.settle stored the preset. SDFGI notice once per session (_told_later).

Criteria: table per row (partial: before only, after in prose); minimum/laptop scope kept (pass by tests/graphics_settings_smoke.gd check_warm_scope, no GPU cold start per preset yet); full start any row compiles nothing (fail: lighting rows only, finding 3); SSAO/SSR/SSIL/SDFGI on in play with dialog note (logic pass by GPU probe, note fails as specified, finding 2); MSAA rows (pass: no such rows); LET ME IN opens the world at once (fail during the view hold, finding 1; pass during the set, shader_warmup_smoke). Pictures of the button and note: pending.

### 2026-12-17: the button hidden (ADR 0429)

The user, 2026-12-17: "Disable the LET ME IN button, just hide it." After a start on the test machine where LET ME IN was pressed 2 s into the land step, the land's variants waited 35 359 ms behind the warm-up's tail. The loading panel no longer shows the button; the let-in path stays. Branch perf/hide-let-me-in-1217.
### Decisions and load test (2026-12-17)

- The user, 2026-12-16, on LET ME IN: "Ignore the let me in for simplicity for now", then "Keep it, if its already there".
  It stays as built; no further work, no picture or acceptance of the button.
- The user, 2026-12-17, chose "Warm the minimal set" for the Minimum preset (ADR 0410): Minimum no longer switches the
  warm-up off; the adapter rule for failing cards and the safe start's Minimum rung do.
- Cold full-map starts (perf_tour, Forward+, the test machine, <storage>/perf/warmscope-1217/): Laptop warm-up 57 s,
  worst frame in play 0.15 s; Full 28 s, 0.12 s; Minimum before ADR 0410 no warm-up, 12.4 s at the start of play and
  0.99 s walking; after, 29 s and 0.11 s.
- Landed: perf/132-let-me-in @ 1f651931b0, perf/132-minimum-warm @ 283eed1e07.

## Rescued 2026-12-22 (Orga)

Rescued from branch review/perf-132-1216 @ dc68163d17. The record held only the first review (HOLD @ 2e57a46dab). Two re-reviews by the same independent reviewer (claude-opus) followed, both LAND: - 2026-12-16 @ 81e36ad199: findings 1-6 pass. Finding 2 (the note in the Graphics dialog) passes in code only; its picture was still pending, and all three rows of the normal-roughness group say "Compiling" even if one is on (cosmetic). Finding 3 passes as a boundary: the rows that swap shaders are PERF.133. shader_warmup_smoke 95 checks, lighting_smoke 363 checks ok. - 2026-12-17 @ c8916d6962: the ARCH.27 fix (FeatureWarm.seen is an instance variable) changes no behaviour. architecture_smoke 46 checks ok on the merged tree. Remaining from the reviews: a picture of the compiling note in the dialog. The LET ME IN button needs none (ADR 0429 hides it).

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
