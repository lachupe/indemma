---
id: "FEAT.565"
kind: "feature"
status: "needs-verification"
priority: "P1"
area: "feature"
renamed_from: []
owner: "unassigned"
landed: "2d505ce0c5a1 2026-12-10"
asked_user: "2026-12-16 2d505ce0c5a1 334a51c29ed3a04f the user decided 2026-12-16: \"Yes, do as you said, close and put stuff on acceptance tab.\" (features and the board fixes to the acceptance page)"
stage: "user"
branch: "feat/565-start-ladder"
---

# FEAT.565 — One start ladder: every risky stage of a start recorded before it runs, and a start after a death comes up safer
## Goal and scope

One owner writes the stage a start is entering (renderer up, warm-up pass, land variants compile, first patch draw,
first world frame, first minute) and "clean" at the end. The warm-up's pending file, the renderer's failed file and FEAT.472's
unclean-exit marker become stages of this record, not files of their own. A start that finds an unfinished ladder takes the
next safer setting for the stage that stopped (Minimum, then Mobile, then Compatibility) and says so on the start screen.

What exists (FEAT.556, landed): `SafeStart` (`src/runtime/render/safe_start.gd`) steps one setting safer after a start that
died, from the start-wide sentinel `user://warm_up.pending`; it does not know which stage died. FIX.1002 (the land bake stays
off after two trips across starts) wants one more key in the same record: build it as a stage of this ladder.

Fact and owner: `start.safe_step` (owner `src/runtime/render/safe_start.gd:next_step`); new: `start.stage_record`.

From the old-GPU hardening plan (docs/plan/hardening-old-gpus-draft.md, section 10, ticket T1); goal row "Old GPUs" in docs/plan/goals.md; the lowest bar is ADR 0292.

## Acceptance

- A start killed in any stage comes up next time with a safer setting and one sentence naming the stage.
- Two starts never die in the same stage with the same settings.
- A clean start ends the row; the player's own later choice in the dialog is kept.
- The old pending and failed files are gone from the code; a check forbids writing them.

## Validation

Rule tests on the pure ladder function (every stage, every setting); a start killed by a test hook at each stage; quick gate. The Mac only confirms.

## Decisions and evidence

- Estimated at two sessions (the hardening session, 2026-12-08). Touches `shader_warmup.gd` and `safe_start.gd`: check the bug hunt's warm-up changes (FIX.1009) first.
- FEAT.567 (the start record) and FEAT.472 (the watchdog) build on this record.
- Built 2026-12-09 on branch feat/565-start-ladder, stacked on feat/573-launcher-hardware-table (FEAT.573, which moved the
  adapter helpers into the safe-start owner). FIX.1002 is a stage rule of the same record and is built here.
- The design, decided by Fable, 2026-12-09 (table and rules: docs/renderer-choice.md, "The start ladder"):
  - **One owner, one file.** `StartLadder` (src/runtime/render/start_ladder.gd) replaces `SafeStart`; the record is
    `user://start_record.json`, written whole and renamed into place. Not the `[indemma]` section of the renderer file: a
    stage is written many times a start and a death in the middle of a write must not cost the player's settings.
    FIX.1002's "no new file" is kept in its sense (no second store): `warm_up.pending`, `warm_up.json`,
    `renderer.cfg.failed` and `[indemma] safe_start_step` are gone, and fact row `start.stage_record` forbids them in src/
    and tools/.
  - **The decision is pure**: `StartLadder.decide(record, seen, mode)` returns the rung, the rows to write, the new record
    and the sentence; `settle()` applies it through `RendererChoice` and `GraphicsSettings`. No static state: the record on
    disk says which process watches it (`watch.pid`), so a test's or a headless run's calls change nothing.
  - **The rung is chosen from the settings the dead start ran on**, kept in the record (renderer, whether on Minimum, the
    warm-up's hold, Land detail): the first rung of the stage's ladder that changes them. This is what makes "two starts
    never die in the same stage with the same settings" a rule the test can hold for every stage and setting; a held step
    number is no longer needed. The renderer a rung wrote is marked `[indemma] safe_renderer` so that Auto holds it.
  - **Stages nest.** The load's row (`world_frame`, then `first_minute`) is open from the first map load until the start
    is stable; the warm-up's pass and the land's two stages are entered and left inside it, and the stage named is the
    last entered and not left. The row opens at the load's beginning, not at the game's first script: a game closed at
    its first screen is no death. A risky stage entered after the clean mark opens the record again.
  - **The renderer stage** can only be written by the process before: the launcher at Play, and the game before it restarts
    for its renderer. Its first rung is "back to the renderer the restart came from", which keeps what
    `renderer.cfg.failed` did (Auto does not ask again for a renderer that died coming up). run.sh no longer moves the
    renderer file away; it takes out the renderer line only, so the other rows survive.
  - **The warm-up's own count is gone** (two deaths in a row, then off for 24 h): its rungs are "heavy kinds out of the
    hold" (the device is no longer proven), then the warm-up row off. See question 1.
  - **Compatibility starts are watched too** (the old file was written only where the warm-up ran).
  - **A death on another adapter** takes no rung and closes the record.
  - **FIX.1009's seal stays where it is.** `PipelineCacheSeal` and the warm stamp say whether the caches are proven
    (`start.warm_verdict`); they are not a stage that can kill a start, and the stamp is still written only once the cache
    is saved. Nothing of it moved.
  - **FEAT.472's marker has no slot yet**: no unclean-exit marker exists in the code today. A death after the clean mark
    is recorded only inside a risky stage; the watchdog can add a stage of its own to `StartLadder.STAGES`.
  - **A test hook**: `--start-dies-in=STAGE` after `--` ends the process as it enters that stage.
- Questions for the user (built as described, not decided):
  1. The shader warm-up switched off after deaths used to be tried again by itself after 24 hours. Now it stays off until
     the player turns it on (Game > Graphics, or the launcher's panel). Keep it so, or bring a timed retry back as a rung?
  2. Installs that ran before this lose their clean mark with the old file: their next start counts as a first start (the
     first start's pick may be written where the player chose nothing, and the heavy shader kinds compile outside the hold
     once). Accept for the testers we have, or read the old file once?

## Answer 2026-12-09

- Question 1 (a warm-up switched off after deaths stays off until the player turns it on; no retry after 24 hours): the user, 2026-12-09: "yes".
- Question 2 (installs that ran before count as a first start once): the user, 2026-12-09: "not sure". Decided by Fable, 2026-12-09: built as it is, no read of the old file. It reaches only a player who never chose a renderer or a preset (FEAT.573 never writes over a choice); for that player the table's pick is the intended first-start behaviour, and the heavy shader kinds compile once outside the hold. A one-time reader of the deleted files would be the old path kept beside the new. Open to the user's word.

## Handoff / resume

Updated: 2026-12-09 CET
Commit: branch feat/565-start-ladder (stacked on feat/573-launcher-hardware-table), not landed; no Fixes trailer yet
Implemented: `StartLadder` with the pure decision, the stage table and the land bake's trip rule (FIX.1002); the writers in
`RendererChoice.check_at_start`, `ShaderWarmup` (the pass, the load's row, the clean mark), `LandBake` (variants, first
fill, trips) and the launcher's Play; `SafeStart`, the warm-up's sentinel and the two old files deleted; run.sh's guard;
facts `start.stage_record` and `start.land_bake_allowed`; docs/renderer-choice.md
Validation (the test machine, 2026-12-09, each through the slot, `tests/run_all.sh --jobs=1 NAME`):
- passed: start_ladder_smoke (every stage and setting, the record over simulated kills at each stage, the land rule),
  launcher_graphics_smoke, launcher_run_smoke, warmup_default_smoke, start_pick_smoke, renderer_choice_smoke,
  architecture_smoke (no allowance raised; the warm-up's two write allowances lowered)
- passed: `python3 -m unittest tests.test_fact_owners tests.test_launcher_export`, `python3 tools/facts.py check`,
  `tools/gdlint_check.py check` on the changed scripts
- NOT run (the machine was held for a package): `tools/quick_gate.sh`; the map tier's `tests/run_all.sh --jobs=1
  shader_warmup_smoke subviewport_jobs_smoke` (both edited for the renamed path); a real start killed at each stage,
  `./run.sh -- --start-dies-in=warm_pass` (and `land_variants`, `land_draw`, `world_frame`, `first_minute`), then a second
  start that must name the stage; `tools/handover_check.sh`
Next action: the quick gate and the map-tier tests, then the kill runs on the test machine; the Mac only confirms
Blockers / unverified: merges by hand with perf/18-warm-gaps (it rewrites shader_warmup.gd and
touches land_bake.gd's frame())
