---
id: "PERF.192"
kind: "perf"
status: "done"
priority: "P3"
area: "perf"
renamed_from: []
owner: "unassigned"
topic_plan: "docs/plan/shader-track.md"
verification: {"measurement": "pixel difference 0 against main at a bare cave wall, a wall with each overlay (moss, dirt, slime, fungus, crust, crystal) and a cave floor, in game views and the GPU kit; ns per pixel before and after on the weak stand-in and the RTX (glbench)"}
fast_check: "shader_compile_smoke on the three renderers; count_ref.py --compare"
deep_check: "the pixel-difference views and glbench"
worker_size: "medium"
implementers: ["6046e22c-8cfd-419c-b4c0-1a2dccc455f2", "Shaders track"]
landed: "e944d4d1bab0 2026-12-23"
landed_work: "c27b3b0e4b41"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# PERF.192 — Cave walls work out moss, slime, fungus, crust and crystal noise where there is none
## Goal and scope

Request: the user, 2026-12-22, verbatim, relayed by the session "Shader": "55 noise calculations per pixel. Mmmm, may this be simplified or pre-calculated somehow?" and "make sure you eradicate silly, stupid, unnecessary and slow things out of our shaders. Make sure to analyse them from two perspectives - slow, minimal settings laptops and normal big desktops." The session "Shader", 2026-12-22: "Item 7: cave overlays only where they exist." Source: <storage>/topics/shader-audit-1222/findings.md, item 7.
Outcome: the same picture; each overlay of cave_shell_top asks for its weight before its noise.
Evidence: src/runtime/world/shaders/cave_shell_top.gdshader (moss, slime, fungus, crust, crystal) works out every overlay's noise and multiplies by its weight. Asking first, ns per pixel on arch's small AMD chip through the audit's glbench (the weak-laptop stand-in; a busy machine, for comparing only): 6.29 -> 5.0 to 5.4 on a wall without any, pixels the same. Every cave floor of the shell carries dirt (bake/cave_shell/tone.py:382), so its noise stays there and the gain is smaller.
Depends on: none. One worker with FIX (cave second stone, filed beside this) since both change cave_shell_top.
Constraints: no look change (pixel difference 0 at a wall without overlays, one with each overlay, and a floor).

Fact and owner: the shader's own file.

## Acceptance

- Pixel difference 0 against main at a bare cave wall, a wall with each overlay and a cave floor.
- ns per pixel on the weak stand-in before and after.

## Validation

Fast: shader_compile_smoke. Deep: the pixel-difference views and glbench.

## Decisions and evidence

- 2026-12-22: filed by the Shaders track lead from the shader audit (the user asleep).

## Handoff / resume

Updated: 2026-12-22
Next action: one worker with the cave second-stone fix.
Blockers / unverified: the audit's numbers come from its own test versions, not from a branch.

## Note 2026-12-22

Worker's tip 27be70fe88 (one commit on main bce1b9c746; cave_shell_top.gdshader +36 -16). The overlay weights are smooth varyings built in vertex() from per-vertex CUSTOM bytes, so a gate is uniform over triangles whose vertices all carry 0. Each overlay asks its weight first: moss, dirt, slime and fungus, crust, crystal including crystal_facet. The noise n runs when dirt, organic or crust has weight, so floors keep it. Every later normalize, mix and max still runs; when crystal is 0 the facet is replaced by bent itself. The stain point is taken once before the branches, so the fungus noise's multiply chain matches main. Hashes per rock pixel: main 35; after, 0 on a bare wall and 8 on a dirt-only floor. Prepared, not run: GPU kit (8 controls, 32 PERF pairs, 32 FIX-against-PERF pairs, batches of 8, about 256 MB peak), bench (bare, all, floor, two-stone; lean and full), count_ref, 13 views (storage topics/shaders-1221/192/views.txt). Fresh review (Opus, high effort) running.

## Note 2026-12-22

Fresh review r1 (Opus, high effort; storage topics/shaders-1221/192-review-r1.md): LAND AFTER FIXES. F1: where an overlay is still worked out, rounding will differ, by the same mechanism PERF.185's kit measured. The worker's version also computes three shared values twice (1.0 - read.a, 0.7 + 0.6 * light, 0.8 + 0.4 * light). Fix: gate only the four noise calls and crystal_facet, and keep main's arithmetic outside the branches. F2/F6/F7 (kit): a 'nothing computed differently' class that must be bit-exact and a 'computed' class reported by size; a distrib control; the stain-gate control split; the sign of zero only at crystal-skipped NORMAL pixels. F10: on the skipped path every reader gets identical values (checked term by term). Fix round sent 05:15. The rule for judging same-picture steps with a branch is now in docs/plan/shader-track.md (How to measure). Filed from the review: FIX.1445 (derivatives read after a per-pixel discard) and PERF.197 (top_two scans twice).

## Note 2026-12-22

2026-12-22 05:31, lead: glbench at 1280x720, 20 draws, caches off. Main bce1b9c746 (inputs remade and checked identical) against d16e58bda9. Weak chip, ns per pixel: bare wall 6.78 -> 5.60 (-17 %), lean 6.29 -> 5.12 (-19 %), cave floor 6.78 -> 5.86 (-14 %), two stones 6.93 -> 5.75 (-17 %). With all overlays on, 6.80 -> 6.85: the gates' overhead is within noise. RTX: 0.88-0.91 in every scene, within noise (the cave's RTX cost is the parallax). Compile proxy within noise. Files: <storage>/topics/shaders-1221/192/bench_weak.jsonl and bench_nv.jsonl. The same picture: the weak kit's skip-class verdict was PASS (64 targets, 0 differing pixels). Where the shader still computes, the largest difference is 4.6e-6. The 13 views in 192/views.txt come after the bake.

## Note 2026-12-22

2026-12-22 05:43, lead: count_ref, main bce1b9c746 -> d16e58bda9. cave_shell_top fragment, left after spirv-opt: 6,012 -> 6,059 (+0.8 %, the gates); texture reads 18 -> 18; the other 59 shaders are unchanged. FIX.1436 on top of that: 6,059 -> 6,073. Files: <storage>/topics/shaders-1221/192/counts-perf.md and counts-fix.md.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
