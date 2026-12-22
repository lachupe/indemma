# The room build track

How rooms get built and drawn faster: the order of the work, who does it, and how it is measured. Written 2026-12-12 from
PERF.100's measurements.

Coordinate the original room build steps below with Bake reshaping. The following runtime work can proceed independently.

## Runtime streaming

On 15 December 2026 the user approved this order. The network, commands and transcript retain first use of
the frame under ADR 0364. A zero allowance stops optional starts even for an old request. Preserve the frame
rate setting. The existing room and model caches own memory. Keep the world format and bake writers unchanged.

1. PERF.112 (fair scheduling). Within the available time, prefer the current room and visible work. Let
   other ready queues age into a turn, lend slack and drop obsolete requests.
   On 16 December the user approved quiet walking, still and catch-up ceilings of 8, 15
   and 20 ms under ADR 0387. Measure the room tasks separately. Measure waits and overruns.
2. PERF.117 (terrain and side jobs). Prepare terrain incrementally, share stable side job inputs and
   measure the remaining cost of mask generation, rings, minimap and model callbacks. Aim for 1–3 ms
   between yields. Consider native code for measured CPU work that stays at runtime.
3. PERF.118 (model reuse). Prioritize predicted exits and a bounded local history behind immediate demand.
   Respect memory pressure, asset changes and the current location. Record hits and remaining placeholders.
   PERF.106 still owns building entire neighbouring places.

Measure entry on foot, standing, return and combat pressure. Report first real nearby detail, oldest missing
visible item, time to completion, held p95/p99, command and transcript delays together. Compare equivalent
world packs, machine settings and caches. The earlier offline start at Bree local:117089 saw a lamp mesh
at 29.98 s and 10.46 s on repeat. It did not reproduce a late lamp after walking. The original measurements
are in `<storage>/perf/bree-arch-1215/RESULTS.md`. Live play and the laptop route remain separate checks.

## Topic acceptance

- Preserve command and transcript priority. Keep transport unchanged. A blocked draw also delays visible text.
- On a cold walk, measure worker stacks separately from a pair of normal Play launches sharing one disposable cache. Record startup caps separately from completed warm-ups.
- Resolve side model availability before posing. Reuse stable data and invalidate it on changes. Coordinate baked dimensions and transforms with the bake owner. Retain the live edit path.
- On return, measure nearby real models, outstanding visible detail and completion time alongside frame and poll gaps. Compare existing exit prediction and per-area history against immediate demand under the same memory limit.
- Test scene reuse and batching only where construction or attachment is measured. Reject stale transforms, discovery leaks, duplicate nodes and retained memory beyond the existing budget.

## Where the time goes

Measured on the test machine in the real game loop, at the Dwarven Halls (room 85, 35 rooms), capped at 60 fps:

- A place's build is about 1.2-1.6 s of fill work, spread over the frames. The first props piece (MapProps.build) is two
  thirds of it: 28 ms a room on average, up to 152 ms. Ground is about 12 ms a room, side facts about 11 ms.
- Inside props: a torch with no wall spot cost 50-85 ms (the strewn floor field; its sort made cheap in PERF.100, the field
  itself still 16-27 ms), wall art 10-43 ms a room.
- The fill's slice is already about what a 60 Hz frame allows (7-10 ms of 16.7 ms). Speed comes from less work on the main
  thread, not from a bigger slice.
- The user's Windows machine (weaker CPU, stronger GPU, more graphics settings) took 16.7 s for the same place.

## Bake work first, agreed 2026-12-14

[ADR 0360](../adr/0360-start-moving-static-room-work-into-the-bake-alongside-the-bake-split.md) changes the start
date and priority. The performance session implements the following steps in isolation. Bake reshaping owns the
one-room edit comparison. The coordinator keeps these branches out of that comparison and the running package.

1. **Side records for props (PERF.108).** Export the tile membership, edge roles, wall height profiles and stretches
   available to murals from the final quantized pieces in 7s. Preserve the edge owner, record order, live exclusions,
   discovery, slopes and which shell draws a wall. Validate the reader against the same pieces, then compare the Halls
   and Bree after a package bake. Startup time saved here cannot be counted as a faster prop swap.
2. **Prop placement (PERF.36).** Keep the existing choice of items in `props_room` (BAKE.131) and the existing
   room tile producer for ground and trees. Use the finished wall spans, ground, ceiling, openings, footprints and
   host order to resolve static placements per room. Begin with wall fixtures including lamps. Keep the order and
   occupied footprints of neighbouring items when migrating a family. Export stable item and model keys, local
   transforms, material and interaction data. Check for identical placement, picking and discovery, including an
   edited room and its affected neighbours. Retain the same solver for live edits. Skip the search for a matching baked pose.
   The user confirmed this on 2026-12-15. Reuse the room queue, indexed readers, stamps and parallel shards.
   Compare a cold run, an unchanged run and a single edit in a private store.
   Keep the superseded prop row experiments held. The shared slot solver owns placement.
3. **Warm-up and creation (PERF.36).** Derive a deduplicated model list from the actual placements in the arrival
   room and its nearest visible exits. Preserve the existing entrance priority (ADR 0329). Measure first playable
   frame, first real lamp, last visible replacement, bytes and cache eviction. Use the existing tile instance
   format for repeated inert geometry where it wins. Keep live light, animation, discovery, fades, doors and picking
   in the client. A node is still attached on the main thread. A transform or buffer can be prepared earlier.
4. **Remaining ground and side decisions (PERF.108).** Profile the Halls again. Move only map-dependent work that
   the existing ground and side producers still leave to the game. Compare clean and single-room results and
   confirm the cost of the new export separately from per-room invalidation.

Time waiting for a worker, time computing, time waiting for main-thread delivery and time attaching must be
measured separately. Check independent requests held behind an earlier job of the same owner. Keep Godot's
threaded resource loader and worker pool. Consider native code for a measured bulk operation such as assembling
transform buffers from packed records. Compare blocked frame times and visible completion on the same route.
A cache policy or priority problem needs queue measurements first.

## Other work

Each step is one ticket and one branch, handed to the coordinator before the next starts.

| # | Ticket | What | Needs a bake |
|---|---|---|---|
| 0 | PERF.107 | One run on the Windows machine with the new Built line; name the cause there | no (the user's run) |
| 1 | PERF.109 | The first place built at full speed behind the start view | no |
| 1b | PERF.102 | Props one item per ladder piece: no piece outlasts the slice | no |
| 3 | PERF.103 | What is still placed at run time computed on the plan workers | no; only for what the bake leaves to the game |
| 4 | PERF.104 | Hanging props and wall art without whole-floor fields | no; a look (torches move) |
| 5 | PERF.105 | Repeated props as one batch per kind and room | no |
| 6 | PERF.106 | The next place prepared before arrival | no |

Placement belongs to the [piece store](bake-track.md#1-the-goal). Recheck the need for steps 3 and 4 after the
baked placements land. Step 0 can run independently. The coordinator lands each branch and runs the package.
Measurements run on the test machine, one Godot at a time.

## How to measure

The real game loop, off screen, at the Halls, capped like the user's vsync:

    tools/godot_slot.sh tools/headless_gpu_run.sh --out=OUT --method=forward_plus --size=1280x720 --data=OUT/data \
      --cache=OUT/cache --timeout=400 --done='^PERFQ frames=' --gpu=auto -- --max-fps 60 --print-fps \
      --script res://tools/perf_quick.gd -- --scene=res://scenes/world.tscn --seconds=40 --warmup=3 --room=85

Read the line "Built The Dwarven Halls...: N rooms in T ms over F frames; the fill ran R ms of the A ms it was allowed; S
frames stopped with nothing ready". Baseline after PERF.100: T 3573 ms, F 45, R 1195 ms, A 512 ms, S 0.
