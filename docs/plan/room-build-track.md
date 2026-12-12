# The room build track

How rooms get built and drawn faster: the order of the work, who does it, and how it is measured. Written 2026-12-12 from
PERF.100's measurements.

The user, 2026-12-12: "write down the plan, performance track. Pass it to the laptop to implement, one by one, in alignment
with bake split, after the split is finished."

## Where the time goes

Measured on the test machine in the real game loop, at the Dwarven Halls (room 85, 35 rooms), capped at 60 fps:

- A place's build is about 1.2-1.6 s of fill work, spread over the frames. The first props piece (MapProps.build) is two
  thirds of it: 28 ms a room on average, up to 152 ms. Ground is about 12 ms a room, side facts about 11 ms.
- Inside props: a torch with no wall spot cost 50-85 ms (the strewn floor field; its sort made cheap in PERF.100, the field
  itself still 16-27 ms), wall art 10-43 ms a room.
- The fill's slice is already about what a 60 Hz frame allows (7-10 ms of 16.7 ms). Speed comes from less work on the main
  thread, not from a bigger slice.
- The user's Windows machine (weaker CPU, stronger GPU, more graphics settings) took 16.7 s for the same place.

## Order

Each step is one ticket and one branch, handed to the coordinator before the next starts.

| # | Ticket | What | Needs a bake |
|---|---|---|---|
| 0 | PERF.107 | One run on the Windows machine with the new Built line; name the cause there | no (the user's run) |
| 1 | PERF.109 | The first place built at full speed behind the start view | no |
| 1b | PERF.102 | Props one item per ladder piece: no piece outlasts the slice | no |
| 2 | PERF.89 in PERF.36 | Prop placement baked into the room tiles: the game only makes nodes | yes (owned by the perf session on perf/36-tiles-store) |
| 2b | PERF.108 | Ground and side layouts baked (with PERF.36's owner) | yes |
| 3 | PERF.103 | What is still placed at run time computed on the plan workers | no; only for what step 2 leaves to the game |
| 4 | PERF.104 | Hanging props and wall art without whole-floor fields | no; a look (torches move) |
| 5 | PERF.105 | Repeated props as one batch per kind and room | no |
| 6 | PERF.106 | The next place prepared before arrival | no |

Step 2 is the large one and belongs to the bake split's piece store: placement becomes a bake step's output, kept per room and
per edit ([the bake track, the goal](bake-track.md#1-the-goal)). Steps 3 and 4 shrink to what step 2 does not cover; read PERF.36's state before
starting either, and never keep a run-time placement beside the baked one.

## When

After the bake split is finished ([the bake track, work in order](bake-track.md#work-in-order)). Until then nothing here touches bake inputs or the
store. Step 0 can run at any time: it needs only the user's run.

## Who

The edit machine's session takes the steps one by one (the laptop: branch, gate, push, PLEASE LAND); the coordinator lands.
Measurements run on the test machine, one Godot at a time.

## How to measure

The real game loop, off screen, at the Halls, capped like the user's vsync:

    tools/godot_slot.sh tools/headless_gpu_run.sh --out=OUT --method=forward_plus --size=1280x720 --data=OUT/data \
      --cache=OUT/cache --timeout=400 --done='^PERFQ frames=' --gpu=auto -- --max-fps 60 --print-fps \
      --script res://tools/perf_quick.gd -- --scene=res://scenes/world.tscn --seconds=40 --warmup=3 --room=85

Read the line "Built The Dwarven Halls...: N rooms in T ms over F frames; the fill ran R ms of the A ms it was allowed; S
frames stopped with nothing ready". Baseline after PERF.100: T 3573 ms, F 45, R 1195 ms, A 512 ms, S 0.
