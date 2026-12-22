---
id: "FIX.1415"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "Shaders track"
verification: {"scenario": "The land shows ground texture when the view opens, on the desktop and the laptop"}
topic_plan: "docs/plan/shader-track.md"
fast_check: "land bake smoke"
deep_check: "land bake log times and one laptop capture batch"
worker_size: "medium"
implementers: ["6046e22c-8cfd-419c-b4c0-1a2dccc455f2", "Shaders track"]
stage: "handed-over"
branch: "fix/1415-land-at-once-1222@66e5f57e59"
worktree: "mume3d-land-1415"
stage_note: "Round 4 (Shader's request): no new static, no private reach, no allowance. Let-go markers in Workers' State; the 'compiled this start' record is FeatureWarm.seen (facts row start.held_kinds); the smoke drives CompileWait and LandBake through public seams (clock_ms, frames_drawn). Fresh review r4 (<storage>/topics/shaders-1221/1415-review-r4.md) LAND AFTER FIXES; R1 300 ms floor test, R2 allowlist reason text (no count), R3 one-frame-early check, R7 comments: done in 66e5f57e59. R4 not taken: frame() hands the Callable over like terrain.rings and made.setup; typed nodes there are outside this ticket. quick.sh clean; landing_kind: runtime code only, no bake. Godot smokes not run (gate freeze)."
assignment: {"session": "6046e22c-8cfd-419c-b4c0-1a2dccc455f2", "name": "Shaders track", "machine": "archalpha", "worktree": "mume3d-land-1415", "branch": "fix/1415-land-at-once-1222@66e5f57e59", "started": "2026-12-22T04:54:41Z"}
---

# FIX.1415 — The land stays a flat blur for minutes: its detail waits for every other compile, and the only stand-in is 2 units a texel
## Goal and scope

Request: the user, 2026-12-22: "I have the feeling we lost quite some quality of the terrain that we previously had. Many terrains look rather weak and bleak." The user, 2026-12-17, at 5702: "Something happened to the background textures, i mean the land textures - they are just gone"; at 5615: "looks like it is going to load soon, but it never does" (FIX.1242).
Outcome: the land has its ground detail when the view opens and keeps it while walking and after a jump, on every preset and renderer that draws near levels. The stand-in under it reads as ground, never as flat colour.
Excluded: light, tone mapping and haze (FEAT.712).
Depends on: FIX.1242 (the 2026-12-19 fallback detail); the waits of the shader warm-up (Shaders track, step 3): the same quiet rule holds both.
Constraints: ADR 0293 (16 texture inputs); ADR 0419; one owner of the land's look (ADR 0212). No second full land shader on screen.

Fact and owner: `tools/facts.py who land_bake` (src/runtime/world/land_bake.gd)

## Acceptance

- Test machine and the laptop: from the view's opening to all near levels drawn, and after a jump to a new place, measured and recorded; the target is agreed with the user from the first measurement.
- The land bake's shaders are compiled with the warm-up's set, before the view opens; they do not wait behind other compiles.
- 5702 and 1882 at play distance show ground texture in the first picture taken after the view opens.
- Failure case to check: a picture taken before the near levels are drawn must not look like flat colour.

Capture rooms: 5702, 1882, 2226

## Validation

The land bake's own log lines (waited, compiled, all baked) before and after; one capture batch on the laptop.

## Decisions and evidence

Read and compared 2026-12-22; no new run was made.

- Until 2026-12-08/10 the land drew its full shader wherever no level was ready. 8551323e46 and 54c1ad001d removed that shader; since then the stand-in is the shipped far levels, 2 units a texel at the finest.
- LandBake.warm_step() starts only when WorkerClock.compiled() says that no worker is in a long run: it waits behind the warm-up's compiles and other long work on the same threads.
- Laptop, Mobile, cold start, 2026-12-21 (<storage>/topics/aa706/laptop-mobile/run/godot.log): waited 193 s, then 144 s more that the log calls its own compile but which was also a wait on a swapping laptop (corrected 2026-12-22, <storage>/topics/shaders-1221/fix1415-reading.md), then the levels filled in 495 s, 89 s and 670 s (tiles restarted by the capture's jumps are in these times). Test machine, Forward+: waited 15-33 s, compiled in 4-19 s, filled mostly in 2-8 s, some 20-42 s and one 158 s.
- The user's picture at 5702 of 2026-12-17 shows the stand-in: ground with no texture at all around the figure.
- FIX.1242 (2026-12-19) gave the stand-in near detail; it did not shorten the wait. Whether it covers play distance is not checked.
- The same Shire farm, 2026-11-24 against 2026-12-21, once the levels are drawn: the ground pictures are all there. What differs then is light and haze.
- Pictures: <storage>/topics/shaders-1221/terrain/.

## Handoff / resume

Updated: 2026-12-22 CET
Commit: none
Implemented: nothing
Validation: none
Next action: decide with the warm-up's waits how the land bake's shaders join the held set; then the fill time on Mobile
Blockers / unverified: which preset and renderer the user played on when the land looked bleak

## Reading and decision 2026-12-22 (Shaders track)

Read only, no run: <storage>/topics/shaders-1221/fix1415-reading.md. The land's own compile adds 0-6 pipelines; its 'waited' and 'compiled' times are both waits in LandBake.warm_step on WorkerClock.compiled(), a whole-pool quiet rule that room builds, tiles, preloads and every compile keep busy (land_bake.gd:301-349). The 193 s + 144 s run was a laptop swapping 10 GB with the GPU throttled; normal laptop numbers: 33-38 s waited, 21-30 s 'compiled', 345-438 s for the first fill. The land's three variants are already heavy kinds of the warm-up's set (compiled before entry, last). Decision (the lead): the warm-up's set compiles them first among the heavy kinds, still alone; warm_step bakes at once where the start showed them or the stamp proves it warm, else shows its pieces at once and waits with WorkerClock.through() (ADR 0478 item 10's rule), never the global quiet. No user decision needed: ADR 0478 item 6 governs a Graphics change in play (from 0420) and stays as written; items 1 and 2 hold (heavy after light, alone); the start gets no longer and no pipeline is added. Separate calls for the user later, with the batch's numbers: the fill's pace on the laptop (frame rate against minutes) and the stand-in's look beyond 60-85 units. Side find filed: FIX.1416.

## Note 2026-12-22

2026-12-22 review r1 (fresh, high effort; <storage>/topics/shaders-1221/1415-review-r1.md): PASS WITH FIXES. Lead decisions: F1 fix as proposed (compiled_ahead only after the warm-up's shown pieces went through; a stamped warm start shows the pieces and waits one round); F2 (a) count the engine's background specializations in the log lines, (b) drop the low-priority marker, (c) whether to keep the land's three variants out of the cap on a capped start waits for the laptop batch's numbers (PERF.179 also cuts the bake variant's vertex code by about 90 %, which changes them); F4 one owner, the land's wait through CompileWait; F3, F5, F6 and F7 fixed on the branch.

## Note 2026-12-22

2026-12-22 05:10 review r2 (fresh, high effort; <storage>/topics/shaders-1221/1415-review-r2.md): FAIL/HOLD. R1 blocker: land_bake.gd declared warmed() twice (no overloading in GDScript: the script would not parse; from round 1, missed by review r1). Lead decision R2: two rounds of through() on every start, the stamp way deleted: the stamp cannot see shader edits in a checkout (releases are covered: pack_loader.gd sets application/config/version per release, which is in the stamp), and one round could then freeze a frame; two rounds cost tens of ms on a warm start. R3 (let-go markers collected without a main-thread wait), R4, R5 fixed in round 3.
