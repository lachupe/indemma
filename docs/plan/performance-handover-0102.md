---
status: current
checked: 2027-01-02
---
# Performance: handover, 2 January 2027

[The track and its order](performance-track.md). Session "Performance tickets" (`d166a7ab-cd58-5fc9-98a4-64cf6941fdbb`, on arch)
hands over to a new session under another subscription, because the user archives this one. The topic: performance of the game and speed of the bake.

## Résumé

- Everything built is on main (`5e33110f7b`, 2 January). No branch, gate, bake, worker or job of this session is waiting.
- Next from outside: the bake planned for 13:00 on 2 January. Its total time is owed to the user.
- What the game does on a real machine is hardly measured: almost every number is from runs without a window on arch. A play log is owed by most tickets.

## The user's words that rule the topic

- "Study performance tickets, categorize, pick the most important and work on them one by one" (30 December). Go from item to item; never ask "next batch?".
- On trial bakes: "No trials, do and see how it performs in the next bake."
- On the C++ move of the height rules: "Park c++ move for now". BAKE.128 is parked with it.
- On the landing gate's list of Python tests: "Raise to 44". The limit of 25 tests for an edit of `layout_hand.json` was not asked about: leave it.
- Relayed by the coordinator, 1 January: "Try to reduce the amount of test runs and screenshot takes though brtter testing and running in the same worktree." So one worktree, only the tests a change touches, one landing gate for a batch.
- On an odd reading in a picture: "We had cases of unnecessary readbacks in unpredictable places. Review the code, i guess. trace usage of gpu" (became PERF.314).
- On the bake's 37 minutes: "How the heck. We implemented a bunch of NUmpy fixes, which got us to like 20."

## First things to do

1. Give the new session the name "Performance tickets" (the board addresses by name), run `tools/status.py brief --topic="Performance track"`, then keep a waiter on the inbox.
2. After the bake of 2 January, if it ran through without a break: compare its total with bake1231b (2,252 s) and tell the user. Write it into BAKE.107, 200, 248 and 249. bake0101b cannot be used, it ran in parts.
   Look at 8f first (the far view): 642 s on one worker in bake0101b, because 8t ran beside it; 263 s on twelve workers in bake1231b, for 1,088 tiles instead of 1,203. Since 1 January 8f waits for 8t (`AFTER` in `bake/step_schedule.py`, `BAKE_STEPS=2` in arch's machine.conf).
3. Then plan and price BAKE.121, "A normal bake redoes only the changed tiles". The user agreed to cut it down and to drop its trial bakes. Tell them the price before building.
4. The slowdown the user saw on Windows: "ran around in noc (goto in), went out and FPS went to about 10, for a while." Sending the frame records with the Report button (FEAT.921) is in 0.6.2 already, but works
   only once the report server is deployed (the user's own step; not checked on 2 January whether it is done). Without it the `frames*` files can be sent by hand. Ask also for the name of the Windows graphics card.
5. The window that closes at once at quit (PERF.320) is not in 0.6.2. When a newer release is out, ask the user to try it on the laptop and on Windows.

## Where each ticket stands

| Ticket | What it is | What is left |
|---|---|---|
| PERF.323 | the list of hidden ways was made in every frame | landed; 1.6 ms a frame proven. Check the land line in a real log, then close |
| PERF.245 | sounds on a step | landed; an area's music 37.6-72.1 ms to 0.06 at most. Real log |
| PERF.300 | rooms built in one go | landed in parts. First loads, room 2746's once 16 ms, a play check. Houses redrawn by a find are left alone on purpose (note of 1 January) |
| PERF.206 | work in every standing frame, and the minute after arriving | online about 60 frames a second in that minute at 8778, 6321 and 1607; rooms are still built ahead after 60 s at the first two. Offline it may take 12 ms a frame. One real log, then decide on closing |
| PERF.322 | the music's first copy and old seeks | P3. Cheap half: keep more than three tracks (`KEPT_TRACKS`, 43 files, 138 MB together) |
| PERF.319 | a frame's land made in blocks | a large change, put behind the other hitches |
| PERF.102, 205, 314, 316, 317, 318, 320, 321 | see the track's table | landed; a play check each. PERF.102 also owes the Halls (room 85) |
| PERF.309 | four late drawers of scenery | not ours: the user gave it to the session Optimize |
| BAKE.248, 249 | the land step and the far view | landed; times from the next whole bake |

Bake steps nobody has explained yet: 5 (486 s, the longest), 7k, 7s, 3 and 6w; the graphics card's time in 8f; BAKE.104. Step 7's 96 s is explained: waiting, no fault.

## Waiting on the user

- Permission to delete old branches. The remote holds about 200 `probe/*` branches of several sessions. This session's own are among those dated 30 and 31 December and 1 January (arrival, first, frames, settle, standing, surround, discovery, start-facts, store-finite, leaves, props, room-pieces);
  also `fix/2141-lost-wake-1231` and `perf/205-first-arrival-1230`. Check each owner before deleting; none may land.
- Whether the old tickets PERF.65, 233, 234, 287 and 297 may be closed, and 26 and 28 to 32, which need only a look (287 is parked).
- The report server's deployment and its secrets are the user's own step.

## Facts found, without a ticket

- Walls 4602 north and 21373 south stand open though the way is secret.
- 101 ways have no bake setting, and 79 cave mouths are drawn as fallback rock.
- FIX.1324: a picture of rooms 13233 to 13235 decides whether 13234 is the round hut the user chose.

## Traps learned

- **Measuring without a window:** do not set `INDEMMA_KIT_WARM=1`. Parts are then loaded on threads, and Godot's stand-in renderer crashes (exit 139). `step.surround` of 0.4 to 0.9 s is also the headless run's own; with a window it is on a worker (PERF.315).
- The probe's stops are bare room ids, `--stops=8778,6321,1607`; `mume:8778` stays in the start room without a word.
- `tests/land_tests.txt` is read by the landing gate. An edit to `bake/shared/piece_runner.py` or `src/shared/map/buried_ways.gd` wakes bake steps: ask `python3 -m bake.needs` before committing.
- `tools/handover_check.py` refuses any red gate, also one that is red on main. Say so to the coordinator and ask for their word.
- `tools/status.py say` takes one receiver. Reviews are recorded with `tools/ticket_review.py record`; write only numbers that were measured.

## Places

- Worktrees, both clean and on main: `mume3d-far-inputs` (the work) and `mume3d-under-body` (board and records commands). One is enough; the second may go.
- In `~/mume/storage/topics/`: `perf-triage-1230/TRIAGE.md` (all tickets sorted), `arrival-minute-0101/` (probe and logs), `hidden-list-0101/`, `found-land-0101/`, `gate-44-0101/`, `sound-steps-0101/`, `room-pieces-0101/`, `land-step-1231/`, `far-view-0101/` (studies and reviews).
