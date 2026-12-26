---
status: current
checked: 2026-12-26
---
# Performance: handover, 2026-12-26

[The track and its order](performance-track.md). Session "Performance" (`bf7ef7b4-52fd-55ff-9c0e-b1ce70bfeb40`, on arch),
handing over to another session.

The user, 2026-12-25: "on the laptop my issues were even entering the city the very first time. Everything lagged immensly."
The topic since then: what the game does on the laptop on entering Bree and standing in it.

## Update after the handover

The laptop session supplied two runs. [Results and next checks](performance-track.md#laptop-measurements-2026-12-26)
supersede the wait and order below. No manual run is pending.

## Original request for one minute in Bree

The user agreed ("Ok, i will.") to stand still in Bree for about a minute on the laptop. The conditions I asked for: a build
from current main, by day, no window open, no Claude session working on the laptop. As of this handover they have not said it
is done. Release 0.3.0 predates all of this work. A checkout needs `tools/sync_checkout.sh`, which rebuilds the native
library; with an older library the game runs, gives no memory back and logs `heap_return` state `missing`.

Read from that log:

| What | Where | Before (build 220527f020) | Hoped for |
|---|---|---|---|
| light + kit.poll + explorer.pointer (PERF.220) | `frames*.jsonl`, scope self time | about 4.3 ms a frame | under 1 ms |
| chimney_shaft + audio.beds + hover_card + ground_loot (PERF.221) | same | about 1.6 ms | under 0.5 ms |
| Graphics card's time | same | 24.6 ms on P cores (188 frames), 19.9 on E cores (30), scale 0.7 | says whether graphics or scripts come next |
| Median frame | same | about 32 ms | |
| Memory given back, and the pause | `startup.jsonl`, `heap_return` on the `settled` row, or a row of its own after a fight | not there | unknown on the laptop |
| Free memory and swap | `frames.history*.jsonl`, `machine_available_mb`, `machine_swap_used_mb` | not there | no swap growth on entering Bree |
| Tiles' facts, first cave's disk wait (FIX.1684) | `startup.jsonl`: `facts_ms`, `models_late` | not there | no mural or cave picture read late |

PERF.2, 18, 108, 220 and 221 were closed on the user's word on 2026-12-25 (in chat to Orga Small), so these numbers have no
open ticket. FIX.1684 is still at needs-verification: it lacks an independent review and a named check.

## Done, on main

| Ticket | What | Landed |
|---|---|---|
| PERF.220 | lights, model loader and pointer do no repeated work while nothing changes | df8f81d90c |
| PERF.221 | the same for the chimney shaft, ambient sound, loot card and hover card; one shared rule, `src/runtime/core/resting_pick.gd` | defbcdfc3a |
| PERF.2, one slice | freed memory goes back to Linux once, as the start settles, or after the fight if in one; the machine's free memory and swap are logged | 9b0b960c82 |
| FIX.1684 | cave, rock and mural pictures are read during Loading | c6b529dd6b |

## Found

- **Memory on the laptop (30.3 GB).** The game's rss + swap was 12.5 GB in Bree; Godot counts 6.9 GB of it. Graphics memory,
  4.0 GB, shares the same RAM. Entering Bree added about 0.5 GB and pushed over 1 GB to swap; one frame of 2.5 s waited on the disk.
- Much of the uncounted part is probably freed heap: `malloc_trim` gave back 4.06 of 10.7 GB on 2026-12-06. The track page's older
  "0.14 GB" (FIX.821) disagrees; the laptop's `heap_return` row settles it. In small tests: about 80 MB in 5 to 12 ms.
- At 00:08 UTC on 12-25, 6.5 GB of the game went to swap with its size unchanged. A Claude session started on the laptop in the
  same minute; that is a coincidence in time, not a proven cause. The user thinks the game filled the memory.
- The user asked whether the core choice is inverted. It is not: P = 0-3, E = 4-11, labels right. Pinning to P cores (PERF.153)
  was measured and dropped: 72/54 ms a frame pinned against 39 ms.

## Not verified

- Every laptop effect above. The pause with gigabytes to give back is unmeasured; it falls when there is no current opponent, so it
  can fall between two opponents.
- The native class was compiled and run on Linux only; no Windows or macOS build of it was seen.
- `look_sky_smoke` failed on "It has a rock ceiling: 'vault'" on sources older than PERF.220 too; I opened no ticket.

## Next

1. Read the user's log when it comes, tell them the numbers, and choose graphics or scripts from the card's time. I had stopped
   small script savings until then.
2. Memory: what fills the rest of the 12 GB. PERF.169 (open, unassigned) is the ticket for it.
3. Mural pictures still read after Loading, with no ticket: `troll-soot-rock_rock`, `troll-frieze-mutton-hunt_rock`,
   `other-centre-flaked-ancient-mural_rock`, `arnor-centre-annuminas_rock`. Check them in the new log first.
4. The Shader session owes the measured cost of a first start (minutes and memory); the user should hear it.
   Shaders, PERF.214 and PERF.216 are that session's.
5. Baked wall facts were to get a reader in the game once the Bake session's design existed. PERF.108 is closed: ask whether it
   is still wanted before building.

Room and model cache sizes, 4-8 GB each, are the user's decision (ADR 0404).

Nothing of this session is running, and no branch waits to land. Local branch `probe/baked-reads-1225` is a probe, not for landing.

## Where things are

- Laptop logs of 2026-12-25: `<storage>/topics/shaders-1221/laptop-compiles-1225/`. The review of the memory slice:
  `<storage>/topics/memory-1225/review-heap-back.md`.
- `<storage>/perf` was deleted on the user's order on 2026-12-25. Many records still cite it; the key numbers of this topic are on
  PERF.2, 220 and 221. `perf_tour.sh`, `perf_quick.sh` and `igpu_rerun.sh` still write there.

## Traps

- `frames*.jsonl` holds only frames over the cap, so its medians are of slow frames. `frames.history*.jsonl` is in UTC; the other
  logs' local time is UTC+1.
- Arch cannot ssh to the laptop: its logs come through a session there or the user.
- Tests and gates ran on the rented machine: `<storage>/rented/rented.sh tests|gate BRANCH`, pushed branches only.
- A branch named in a ticket's record lands only with a `Fixes:` or `Root:` trailer; `Root: ID` leaves the ticket's stage alone.
  `handover_check.sh` passed without one on 12-25 and `land.sh` then refused the branch.
