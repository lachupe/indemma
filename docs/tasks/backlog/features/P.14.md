---
id: "P.14"
kind: "feature"
status: "superseded"
priority: "P2"
area: "performance"
legacy_id: "P.14"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "4969-5017"
closed: "2026-10-29"
---

# P.14 The shader warm-up

## Current triage

Priority follows current geometry/presentation focus; review the dated scope before implementation.

Evidence: Legacy source retained; implementation and remaining scope not independently rechecked.

## Acceptance and validation

Resolve the observable requirement below against current contracts; retain focused contract/behavior verification and explicitly report visual/live omissions.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 4969–5017

- **P.14 The shader warm-up** (F H · U H · I H · C M) *user, 2026-10-02: "I would try to preload and stream as much
  as possible in advance"; "loading a second longer is no big deal"; owner: followups (session "warm-up", archived 2026-10-02)*. Built
Built 2026-10-02 (ShaderWarmup, src/runtime/render/shader_warmup.gd; on by default except as noted below; the 2026-10-02 reach-wait fix ef480ea7 and the 2026-10-07 pipeline-cache chunk measurement are history); open parts below; history in docs/history/todo-done-2026-10.md
  for no pipeline (7-9 without, two frames of 0.55 s and 1.3 s), the view 8-11 s later, once. Left:
  1. The ThinkPad's run (the Intel GPU, cold, on against off: TASK.md has the commands); nothing ran on Intel.
  2. Forward+ by default: it gains there too with a cold cache; the user's call (one line, `ShaderWarmup.wanted()`).
  3. The first view is held blind after a cold pass (the body can move): a word in the middle of the screen, or the
     load's own hold, would say so better than the panel's line.
  4. The Shader Baker for the release export (the shaders' compiled code in the build; needs an export under xvfb
     on Mobile and a resource with one material of each kind): not tried.
  5. Rooms built ahead of a walk (P.13) get the same for free: a room standing hidden for a moment before it is
     shown has its pipelines compiled in the background; the window shows a room in the frame it builds it.
  6. The shipped list is recorded by hand (the test prints how; it fails once a walk meets more than 12 kinds the
     list lacks). Shaders made in code other than the surround's, `ImmediateMesh` surfaces and particles are not in it.
  - **The Intel iGPU, the round run 2026-10-07** (docs/warmup-intel.md section 7; the lines in
    archive: tasks/igpu-rerun/TASK.md (git tag docs-archive-2026-10-21), "Warm-up session notes, 2026-10-07"): the candidate's six runs on the ThinkPad hung
    in none, the control included; `--warm-hold=hidden` had no frame over 250 ms in the walk (171 ms worst) against
    one frame of 46.9 s with the warm-up off. Landed from the branch `warm-up-intel-off`: the warm-up still OFF by default on an Intel adapter (the
    branch `warm-up` switches it on on Mobile: one line of `ShaderWarmup.default_on()`, after item 1 below), the
    hidden hold there where `--warm-up=on` forces it and the pipeline cache's chunk at 64 MB, the flags as overrides, the sentinel
    trying a dead start once more (off after two deaths in a row on one adapter and driver; a cold pass gone through
    clears the count), the panel's line saying that the world appears once its shaders are ready. Left:
    1. **The hang of 2026-10-02 is not explained.** Mesa (26.0.8-1ubuntu0.3) and the kernel (7.0.0-34) are the ones
       of that day, so no driver fixed it; no run of the round was the hanging configuration itself. A second round
       on another day, the machine idle and on `performance`, with a cold run of exactly that (`--warm-up=on
       --warm-hold=blind --pipeline-cache-chunk=0.25`) beside a cold run with no flag.
    2. After the round the user's display stayed black on wake-up until `hyprctl dispatch dpms on`; cause unknown,
       the round's GPU work is one suspect. The kernel's log as the session that wrote this read it (user in group
       `adm`) has no kernel line at all between 12:10 and 13:28 that day; the user's own check: `sudo journalctl -k
       --since "2026-10-07 12:45" | grep -iE "hang|reset|i915|xe"`.
    3. The everyday start: run 5 (warm caches) was taken for cold (181 pipelines in 7.2 s, 40.04 ms each against
       `COLD_MS_EACH` 40, at a load of 5) and its view held 32 s. Measure a warm start on the idle machine; if its
       pass is near 40 ms a pipeline, the threshold or the hold's wait (32 to 40 s for the workers' clocks to stand
       still, on every GPU) needs work before the default is comfortable.
    4. The same check on the release build (the round ran the editor binary), in a real window, and this tree once on
       the NVIDIA and Radeon machines (their defaults are unchanged; the sentinel's rule and the panel's line are new
       there). Forward+ on Intel is still off by default: nothing ran it.
       The confirmation run (today's main merged, another Godot beside it) had 56 frames over 250 ms in the walk into
       Bree, all of them `fill` (the rooms' building on the main thread, 239 to 799 ms), none the shaders': the
       round's runs on the tree of 2026-10-02 had one or none. Not the warm-up's, not looked into.
    5. A cold start is now 107 to 184 s of loading on this GPU (17.6 s and one frame of 47 s without the pass), then
       13 to 40 s of sky before the world: the user's call whether that trade is the one wanted, or `--warm-hold=none` (no 40 s, but frames of 3 to
       4 s in the first walk), or the Shader Baker (item 4 above).
  - **State 2026-10-08:** nothing of P.14 changed on 2026-10-07/08 beyond the round above. The branch `warm-up`
    (the warm-up switched on for Mobile on an Intel adapter) exists on the laptop only and was never pushed (origin
    has main, `frame-cost` and `tree-lite`); it waits for item 1 of the round. Items 1 to 5 of the round are all
    Intel's and the laptop's; the desktop (RTX 3060 Ti) can do the NVIDIA half of item 4 (a real window: ask first).
    `frame-cost` on origin is a probe to be measured on the laptop's Intel GPU, not landed on purpose.

## Handoff / resume

Triage 2026-10-29 (plan-2026-10-29/TRIAGE.md §1): superseded; superseded by FEAT.136 drafts (PERF.22, PERF.9, PERF.11, PERF.17)
