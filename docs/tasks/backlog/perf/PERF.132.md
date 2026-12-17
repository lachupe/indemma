---
id: "PERF.132"
kind: "perf"
status: "open"
priority: "P1"
area: "perf"
renamed_from: []
owner: "unassigned"
verification: {}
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
- A `balanced` or `full` cold start: the full pack compiled; switching any Graphics row in play compiles nothing.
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

## Handoff / resume

Updated: 2026-12-16 CET
Commit: ticket only
Implemented: nothing yet
Validation: none
Next action: the probe (outcome 1)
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
