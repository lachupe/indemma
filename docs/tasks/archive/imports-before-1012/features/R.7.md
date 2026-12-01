---
id: "R.7"
kind: "feature"
status: "superseded"
priority: "P2"
area: "performance"
legacy_id: "R.7"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "5108-5133"
---

# R.7 Room scale by the square root of the area

## Current triage

Priority follows current geometry/presentation focus; review the dated scope before implementation.

Evidence: Legacy source retained; implementation and remaining scope not independently rechecked.

## Acceptance and validation

Resolve the observable requirement below against current contracts; retain focused contract/behavior verification and explicitly report visual/live omissions.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 5108–5133

- **R.7 Room scale by the square root of the area** *user, 2026-10-02*: **done**, abfde9e5 (MapLayout.scale_of() is
  min(1, sqrt(width × depth)); 76 rooms changed scale).

  - **The release build on the ThinkPad, 2026-10-08/09** (release 20e8c90b, `tools/make_release.sh`, Mobile, a
    real window; item 4 of the round, in part). Start 1, 20:34, the default (warm-up off on Intel), the pipeline
    cache last written 2026-10-08 00:00, so cold for the day's shader changes (FIX.80-82): the first view's frames
    of 1.5 and 0.6 s, then `Couldn't wait for Vulkan fence (-4)`, the device lost, the kernel's "GPU HANG: ecode
    12:1:84dfd7f5, in mume3d_release", a crash about 2 minutes in. **So the warm-up off hangs too**: until now only
    cold passes with it on had hung, and off had been one long freeze and no hang. Start 2, the same flags, right
    after: no hang, the Dwarven Halls built in 42.9 s (the pipelines compiled at the draw), the land in 11.2 s.
    Start 3 (01:38), `--warm-up=on`: the pass 10.0 s, 308 pipelines from the caches (33 ms each), the Halls in 2.6
    s, no frame over 0.75 s, no hang; it then crashed at exit (FIX.118). One hang in two cold-ish starts with the
    warm-up off weighs on the default for Intel (item 1).
  - **Done 2026-10-09 (d8e9c49c, merged 2eec44c9):** the warm-up on by default on Intel too (the user: "may be turn it
    on in general?"), hidden hold and 64 MB chunk kept. Left: a cold start on the ThinkPad with the new default, in a
    window (the next release run), and the Shader Baker (item 4).
  - **P.9, the fixed bake (storage/bake/adra-2026-10-09):** the user's window run with it was under heavy IO and swap
    (load 9, 4.8 GB swapped): land 139 ms a room against the morning's plain 89, not a fair comparison; the user: it
    "felt much better than anything before" (render scale, floor shaders and warm-up are in it too). Pending: the
    comparison on a quiet machine (plain first, then --bake, same route; compare "Built the land" ms per room). If the
    bake's file reads block, load the 172 MB in one go at start.
    **Not settled (Release build, 2026-10-10):** the only fixed-bake window run (139 ms/room) was on a swapping,
    IO-loaded machine, and the plain run after it never logged "Built the land"; nearest plain figures: 89 ms/room
    (morning, quiet, Mobile), 147 (evening, busy, Forward+ 75 %). Needs plain then --bake, same route, on a quiet
    machine with the power cable in. Found on the way: the plain run had the same multi-second freezes (2.7, 3.1,
    1.4 s blocked in before.other), so those come neither from the bake nor from the C++ bands.

## Handoff / resume

Triage 2026-10-29 (plan-2026-10-29/TRIAGE.md §1): superseded; superseded by FEAT.136 drafts (PERF.22, PERF.9, PERF.11, PERF.17); P.16 decided 10-11
