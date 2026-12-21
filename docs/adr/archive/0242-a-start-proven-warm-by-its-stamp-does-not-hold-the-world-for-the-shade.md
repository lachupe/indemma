# 0242 — A start proven warm by its stamp does not hold the world for the shader warm-up
Status: superseded by 0478
Date: 2026-12-04   Decided by: the user (decision D1 of FIX.821's plan, asked in the Release build session)
Tags: start-up, render, perf   Tickets: FEAT.422, FIX.821

## The user's words
> "We actually want the world to be built and ready, so that when the user clicks play, evetything is ready"

2026-12-04 16:5x, on Play waiting for the whole pass (2-3 minutes a start on the test machine before P2 was found):
> "I'd like to do the following - allow to log in after shaders are compiled, do the warm-up with small visual progress bar."

2026-12-04 23:4x, asked how a typed `play NAME` should wait during the warm-up:
> "I thought we said we allow users to click on play during warm up. compiling is another story"

D1 ("On a start proven warm, may the world be built at once while the shaders are re-checked behind it, with online
Play still waiting for that check to end?"), 2026-12-04: "Yes (Recommended)".

## Context
Every start ran the whole shader warm-up again and held the load for it: 1492-1576 pipelines, the world in after
63-192 s, though nothing was compiled (the shader cache gained no file, the pipeline cache was not rewritten). The pass
had no memory of having run. Its verdict ("cold" at 80 ms a pipeline) came after the set and misjudged warm starts
whose pipelines took ~150 ms each on a large pipeline cache (FIX.821, <storage>/fix821/WORKER-PLAN.md P1).

## Decision
1. A pass that goes through uncapped (its set and its tail) writes a **stamp** for its device (`user://warm_up_stamp.json`):
   the Godot build, the game's version and shipped kinds, the device key (renderer, adapter, driver), the root
   viewport's pipeline-relevant settings, the shader cache's file count and whether the pipeline cache file is there.
2. A start whose stamp matches (`ShaderWarmup.warm_by()`, the one owner: every field equal, no fewer shader cache files,
   the pipeline cache still there) holds neither the load nor the first view: every kind goes to the tail, which
   compiles after the view. The world is built at once.
3. Where that tail compiles a shader from its source all the same, the stamp is deleted: the next start holds again.
4. Without a matching stamp the pass holds the load as before. Cold or warm is no longer judged by time: a set is cold
   with no stamp for the device or where the shader cache grew.
5. (Replaced by item 9 on 2026-12-04 23:4x.) Online Play (ADR 0209 item 3) still waits until the pass, tail included, is done (`ShaderWarmup.done()`); offline
   never waits (kept by the user's answer of 16:5x above). The gate is built in the same change (the user: "Build it in FIX.821"); a failed load ends the pass
   without a view, so it never locks Play. Not held yet: a `play NAME` typed to MUME's menu and MMapper's own login.

6. The warm-up shows its progress small: the start's one line at the bottom (LoadingPanel, "Compiling shaders · N / M"),
   which counts the tail's kinds too, so it runs until Play opens.
7. A pass proven warm by its stamp moves on from a batch as soon as every worker thread has broken off once since the
   batch's marker (`WorkerClock.through()`): a compile is one unbroken run, so nothing asked for is still compiling. The
   fixed quiet wait (`WorkerClock.compiled()`, CLEAR_MS = 1.5 s a batch) stays for cold starts, where a compile may
   pause in the driver. FIX.821 P2: that wait, not the pipeline cache, was most of each pipeline's 100-150 ms (a
   driver bench: the cache's size query takes 0 ms at 164 MB; the gate's smoke: 6.0 s of a 6.2 s set was the wait).
   Measured warm (M-batch 1): the quiet wait 44-85 s -> 19 s, online Play 117-209 s -> 93 s.
8. On a start proven warm, the batches overlap: a batch goes on to the next without the marker (its pipelines come from
   the caches as it is bound); only the materials and the last batch wait for the marker and `through()`, which covers
   every batch before them (`ShaderWarmup._overlaps()`). Cold starts keep a marker a batch.
9. Play waits for compiling, not for the warm-up (the user's words of 23:4x above; they replace item 5 and D1's "still
   waiting for that check"). Online Play opens once the world is prepared (every start step but the shaders') and the
   warm-up holds it no longer: `ShaderWarmup.holds_play()`, the one owner, is true while a start not proven warm by its
   stamp runs its pass (it compiles), false on a warm start, whose pass re-checks the caches under the small line of
   item 6 while the character plays. A warm start whose tail compiles all the same (item 3) has opened Play already;
   the next start holds. A typed `play NAME` and MMapper's own login are not held: on a warm start nothing is to wait
   for, on a cold one the Play button says how far.

## Why
The world stays built behind the start window (the user's words above), and a warm machine should have it ready in
about the time the map takes to load, not two minutes later.

## Consequences
- Refines ADR 0209 item 3: "the held shader set" is the whole pass on a start proven warm.
- The first start after this lands, a Godot or game update and a driver change each hold once, then stamp.
- FIX.821's later slices: S2 (which kinds hold a first start), S3 (the pipeline cache).

## Sources
FEAT.422, FIX.821; <storage>/fix821/WORKER-PLAN.md (P1, S1); src/runtime/render/shader_warmup.gd (warm_by, stamp_now).
