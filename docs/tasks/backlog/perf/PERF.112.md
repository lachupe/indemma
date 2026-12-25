---
id: "PERF.112"
kind: "perf"
status: "done"
priority: "P1"
area: "perf"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "Quiet catch-up yields immediately to input and combat and restores the regular ceiling as nearby work drains"}
topic_plan: "docs/plan/room-build-track.md"
fast_check: "frame_budget_smoke and room_ladder_smoke with pressure and deadline transitions"
deep_check: "Match pack and settings on the Bree arrival, recording text latency and missing detail"
implementers: ["01a27600-f831-7392-80c3-94078c569be0", "31406a2e-7fe1-4496-9608-1f40045aaa57", "coordinator-85f0ef5cd1ff"]
landed: "796826e35863 2026-12-16"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# PERF.112 — Share frame time fairly between loaded models, rooms and nearby terrain

## Goal and scope

The user, 2026-12-14

> Can you please check the actual loading and async time budgetting - if they are fair and there are no issues?
>
> Also, could loading be more adaptive? If the frame renders withing, lets say 5ms - let loading work for 10ms?
> May be even drop the framerate a bit to allow the details to be loaded.
> This is a question of a health balance, right?

Make progress on the visible scene predictable while keeping movement, typing and the transcript responsive.
Part of PERF.50 (main thread held under about 15 ms). PERF.111 moves direct prop replacement to the room
ladder. PERF.102 splits the room's props. Neither schedules the remaining consumers of frame time.

## Audit on 2026-12-14

- `frame.stream_slice`, FrameBudget.stream_slice, follows ADRs 0313 and 0325. While moving it smooths
  non-streaming held time with weight 1/8, subtracts it from DrawReach's target (12 ms near, 15 normal/far)
  and clamps the remainder to 4–12 ms. A 5 ms base buys 7 ms on Laptop, 10 ms on Balanced. No step for
  600 ms and camera still for 300 ms gives 12 ms even if the base is high. GPU time is recorded separately.
  The fps limit affects slow-frame logging, not this calculation. A 5 ms GPU reading alone says little
  about main-thread capacity.
- FrameBudget.take ignores owner and priority. Call order decides. KitLoad.poll checks every file in flight
  before its timed section, then delivers all callbacks for a file together. ModelMeshes._arrived can remake
  several meshes. A ready file can consume more than the remaining time. KitWarmer.poll limits prefetch
  to six concurrent files. Direct misses bypass that limit. Reads run on threads, delivery on the main thread.
  JobQueue.poll skips unfinished jobs but keeps each owner's result order. RoomPlans sends urgent rooms
  first in batches of up to six, with two workers in this run. Check whether a slow batch holds back a
  later urgent result before changing ordering.
- MapWindow.stream can give a building horizon all time before rooms. The room ladder gets the remainder
  before retiring, warming, ceilings, roofs, stand-in scans and ahead work. Ring0Tiles.build_step checks
  the deadline before starting a tile. WindowRoofs.sync_dirty_roofs and build_waiting_ceilings,
  SideKitDraw.build_looks and CaveFormationDraw.make_shapes can start one item even at zero. PERF.99
  intentionally guaranteed progress for sides and shapes. Removing this alone would starve those queues.
  KitWarmer.poll also runs before the timed scan. MapWindow can start local_spaces.build_space_ahead
  without checking the remaining time.

### Observations

In the earlier off-screen delayed lamp probe (PERF.111, test machine, Laptop preset, 30 fps cap), the room
ladder used 2707 ms over 141 frames with a positive allowance totalling 1486 ms. Zero of those frames
stopped early for lack of ready work. This count excludes frames with no allowance.

An external FrameBudget subclass recorded every take during a second controlled Bree arrival on the runtime
branch at 08a2c637c8. See `<storage>/perf/bree-detail-1214/` files audit.gd, audit.log and stats.py.
Headless with threaded reads enabled, 30 fps cap, local 117089, record from building_place until place_built.
128 complete frames called fill.warm before the signal. All had a 12 ms cap, 127 were still.

| Request | Calls | Returned zero |
|---|---:|---:|
| Model delivery (kit.swap) | 55 | 0 |
| First room fill request | 128 | 19 |
| Model prefetch | 128 | 123 |
| Dirty roofs | 128 | 123 |
| Side mesh preparation | 29 | 29 |
| Cave shapes | 17 | 17 |

All 19 frames with no room allowance ran model delivery. Side mesh preparation still charged 90.9 ms
in total, up to 15.1 ms in one frame. Charged work exceeded the cap in 127 of 128 frames.
A zero return measures opportunity, not whether that owner had work. Late queues can remain empty.
The dummy renderer reported resource errors, a package was active and there was no GPU presentation.
Use this trace for scheduling evidence only. This does not measure a laptop or establish the cause
of the reported land cover delay.

## Proposal and acceptance

1. Keep one budget owner. Let ready visible work take a turn before background work. Reserve enough for
   one small ready piece when the current room is waiting, then nearby terrain and houses. Rotate or age
   waiting queues, lending unused time immediately. Split costly deliveries between callbacks while
   preserving dependency order. Break up individual oversized jobs. Record overshoot and wait age.
2. Keep the existing moving targets initially. Test a still-only allowance based on measured spare
   main-thread time, with a margin for input, a quick decrease on slow frames or input and a slow
   recovery. Compare the current policy with this one before trying any lower fps target.
   The user's question has not changed ADR 0325 or approved a frame rate change.
3. Test an endless stream of completed files, a near tile, a waiting room and distant work together.
   Assert bounded progress for each ready queue, no optional starts after the deadline, no loss when
   a slice expires, and prompt return to walking behavior. Cover frame_budget_smoke, kit_load_smoke,
   room_ladder_smoke and the affected world owners. Run the quick gate.
4. Compare on matched data without competing jobs. Measure first real nearby detail and ground cover,
   oldest visible placeholder, held p95/p99, input delay, GPU and frame pacing. Include start, walking
   into Bree and standing still, on Balanced and Laptop. Verify the actual laptop separately.

## Play priorities, 2026-12-15

ADR 0363 and PERF.116 add evidence for the next scheduling change. Preserve the cap and
reserve time for command processing and text before deciding the streaming allowance.
Use observed ready work, poll gaps, text delays and delivery backlog alongside activity.
Enter strict pacing immediately for combat including mobs, with the tightest allowance
on a reported enemy player. Keep a short recovery period after the last signal. Treat
unknown data conservatively. Only relax for a quiet, stationary player. Split expensive
jobs so they can yield. A changed allowance cannot interrupt a job already running.
Measure progress of nearby detail even under strict pacing. Thresholds remain open.

## Adaptive play budget, 2026-12-15

> Ok, go for the adaptive budget too. Make sure networking and text rendering always have priority, especially in combat.

Implemented ADR 0364 on the release trace branch. FrameBudget uses live pressure independently
of sampling. Move model delivery behind the link and console. Rotate read checks and yield
between callbacks of one model. While online give the model poll up to half of the remaining
slice, returning unused time to the frame. Apply the remaining allowance before optional
roof, warmup, space, side, cave, filler, cover and terrain work. Keep the prior offline rules.
Report the active reason and allowance beside the timing evidence.

## Handoff / resume

Updated 2026-12-15 CET. The adaptive slice is ready for integration. Frame budget, console
and kit checks run headless. Check live behavior through the local release trace. Remaining
work on this ticket includes fairness among late queues, ready wait ages, individual expensive
jobs and measuring visible completion under sustained pressure. No GPU or live play claim.

## Follow-up approved on 2026-12-15

The user said “Ok, go as you planned, update the track first.” The adaptive budget and release
trace landed at f0abedf036. First implement fairness within that allowance. Keep queue age,
unused time and service cost visible. PERF.117 covers terrain and side preparation. PERF.118
covers model read-ahead. See the [track](../../../plan/room-build-track.md#runtime-streaming).

## Runtime queue turns, 2026-12-15

ADR 0369 adds one reservation for a denied queue inside the shared allowance. Age breaks
persistent priority differences. Callers report readiness, limit optional starts and return
unused time. Keep measuring completion separately. The one-second play sample records
wait_frames, wait_queue and stream_over_us. Check continuous demand and the zero cap in
frame_budget_smoke, plus the room, side, ring and model smoke tests. Live traffic,
GPU presentation and progress after walking into Bree remain unverified.

## Current work 2026-12-15

Frame scheduling merged in `36ab3d552e`. Performance still needs the on-foot and return trips through Bree to check queue fairness, latency and visible progress.


## Quiet scenery, 2026-12-16

The user approved the adaptive quiet budget in ADR 0387. The two capped Play attempts
recorded 656 and 627 clear arrival frames at 4 ms each. The largest room.props totals
were 195.5 and 158.68 ms. These are aggregate frame costs across multiple operations
on the older build. Both runs predate the final static slots in PERF.36.

## Acceptance

- Use the selected FPS period and measured base work for quiet play. Allow at most 8 ms moving, 15 ms still and 20 ms still with substantial nearby work.
- Preserve offline behavior, immediate traffic and danger limits, gradual recovery and the elapsed deadline.
- Separate the final room stages with a chance to yield while preserving order and completion signals. Distinguish item preparation, placement, node work and final room work in traces.

## Validation

Check capped and uncapped states, exhaustion and priority changes in frame_budget_smoke.
Exercise ordered completion and cancellation in room_ladder_smoke. Compare the same
walk on the same pack after landing. Record time to visible detail and text delays.

## Nearby walls and props, 2026-12-16

The user asks why detail can be late while frames keep moving and why it still costs CPU
and GPU time. Distinguish this case from a long draw stall. In the older warm laptop
walk the first arrival sample had 68 rooms pending and no model reads queued or flying.
These are whole-window counters. They cannot time an individual inn wall.

On the current headless Bree route, nearby sides got no time on 22 of 70 selected walking
frames. Room and model work could outlast a reservation. The side queue also enumerated
the whole active frame before asking for a single missing tile, even with less than a
millisecond to spend. Under ADR 0369, protect a missed turn from competing batches and
query the baked tile index within reach. Preserve the body priority, player deadlines,
visibility and storeys. Compare the same offline route and check exact tile parity.

The user clarified that trees, grass and land can also arrive tens of seconds late even
underfoot. Time the current room separately. On the unchanged client, the starting outdoor
room's cover chunk attached after 17.350 s and grass after 18.717 s. Neither registered
demand and both used the same settle label. Apply the same turn policy from the first
request through worker collection, chunk delivery and model renewal. Keep indoor and
idle layers out of the rotation.

## Headless comparison, 2026-12-16

The 30 FPS offline link probe used the laptop preset, no sends and a 23-step Bree walk.
The initial wait was in unknown pacing, then clear while walking. In one unchanged run
the starting room's first side tile took 24.161 s with a 33.3 ms median frame during
selected turns. Of 523 selected turns before attachment, 291 exhausted the shared cap
and another 222 lost their elapsed headroom. The symptom varied with host load.

The broader paired run in `storage/perf/turns-1216` compared allbase and allnew before
the final mask micro-optimization. First current-room side tile took 2.684 / 1.537 s,
cover 17.350 / 1.870 s and grass 18.717 / 2.470 s. All starting cover chunks attached
by 18.517 / 8.903 s and grass by 19.884 / 10.004 s. During movement through outdoor
frames the current grass chunk was missing on 54/76 and 30/77 samples respectively.
The largest gap between sampled land detail keys at the start was 7.033 / 3.367 s.
The optional ring tile path was inactive. Current-room side tile misses while walking
were 7/240 and 10/242 frames. Whole-route improvement is still unproven.

The near lookup median fell from 608 to 28 us at 112 m across 250 locations.
Checking the same 192-square mask in eight-row blocks fell from 175 to 22 us unchanged
and 196 to 48 us with one changed texel. Keep timing advisory. The headless renderer
reported dummy resource errors in both versions. These are scene and queue timings.
Check actual visibility, tree and prop replacements, ground and text latency on a
rendered laptop run. No reduction in GPU cost is claimed.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
