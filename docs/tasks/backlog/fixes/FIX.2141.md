---
id: "FIX.2141"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
track: "Performance track"
landed: "345cc51b5b21 2026-12-31"
user_word: {"quote": "Ok, close bugs in verify state.", "day": "2026-12-31", "source": "chat with the Bugfixing session, 31 Dec about 20:38, after its table of open bugs", "recorded_by": "2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a"}
closed: "2026-12-31"
---

# FIX.2141 — Urgent pool work can wait until a background group ends
## Goal and scope

An urgent task handed to Godot's WorkerThreadPool right after a background group often does not start until that group ends, although threads are free. PERF.228 made background groups low priority so that the draw passes them; this shows it does not always pass.

## Acceptance

- The cause is named: the engine's waking of threads, or our use of it.
- The probe shows 0 stuck rounds, or the ticket says why that cannot be reached and what it costs in play.
- fan_out_smoke no longer goes red by chance; its check keeps its meaning.

## Validation

fan_out_smoke, and the probe below in several runs on a loaded machine.

## Decisions and evidence

2026-12-28, rented machine, 32 threads, 22 low (ratio 0.7), other runs beside it. One round: a held group of 64 items, then one urgent task; stuck means not done after 1.5 s with the group still held.
Run a: group posted directly 19 of 38 stuck, through FanOut.start() of FIX.2129 21 of 38. Run b: 20 of 26 and 20 of 25. So FIX.2129 neither causes nor worsens it. Rounds that passed took at most 6 ms.
The group posted directly is what FanOut.start() does on main today. In a gate fan_out_smoke went red once for it (20 s wait, line 33, storage/bugfixing-ten-1227/gate-bake.log), and passed in the gate before with the same code.
Unknown: how often it happens in the game, where groups end by themselves, so the cost is a delay up to the group's length. Not looked into yet: whether the pool misses a wake-up (inferred, no engine code read).
Probe and logs: storage/bugfixing-ten-1227/2141-race/.

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>

## Note 2026-12-28

2026-12-28: Performance takes this (fan_out.gd is its file), cause first, after tonight's laptop runs. Cost in play so far, laptop, main ed06893ce5, 3 warm starts with the PERF.228 fix: main thread blocked 0.17 to 0.21 s in the first-view frame (9.6 s before), no later frame over 2.0 s. So the case did not show there; 3 starts do not rule it out. storage/topics/laptop-1228/RESULTS.md

## Note 2026-12-28

2026-12-28 CAUSE PROVEN (engine 4.7.2, same code in Godot master): WorkerThreadPool._thread_function takes a task and releases task_mutex; current_task is set only later, under a second lock in _process_task. In between the thread looks idle, so _notify_threads gives an urgent task's only wake to a thread that is already taken, and no other thread wakes. Probe probe/2141-window-1228 @ 6eb08709bc, rented, 32 threads, 22 low: urgent at once 40 of 46 stuck; after all low threads began plus 5 ms 0 of 45; at once with one empty urgent task 5 ms later 0 of 45 (6 ms at most). Direction: a wake that does not come from the main thread, since the draw may be blocked; on top of FIX.2129's start().

## Note 2026-12-31

Branch fix/2141-urgent-wake-1231 @ 9df424cfc0 (2026-12-31). Cause: the engine gives an urgent task's one wake to a thread that has just taken a background task and still looks idle. Fix in Workers only (no bake input): a background group runs as lanes, each lane first posts an empty urgent engine task. Race probe (probe/2141-urgent-race-1231, two runs, 32 threads): a raw group left the urgent task stuck in 80 of 101 rounds, the lanes in 0 of 202; these runs were on 345cc51b5b, before the last commit, which changes only how a label's first group is told. fan_out_smoke now repeats its check up to 10 times: red on the old code, green on the branch. Left as it is: a single long low priority task (wall_columns.gd, minimap.gd, shader_warmup.gd, inspector.gd) posts no wake and can still swallow one; unlikely, not measured. How often the fault paused the game in play was never measured. With the next bake: remove FanOut.start()'s first parameter and _behind_first, unused now; fan_out.gd is an input of the far tiles, so not before.

## Note 2026-12-31

Handed over 2026-12-31. The third race run agrees: in all three a raw group left the urgent task stuck in 120 of 156 rounds, the lanes in 0 of 312. On 9df424cfc0 itself: landing gate passed and 6 of 6 further thread smokes, side_fill_smoke included (the first version aborted there at exit, 134).

## Closed by the user, 2026-12-31

> Ok, close bugs in verify state.

Source: chat with the Bugfixing session, 31 Dec about 20:38, after its table of open bugs. Recorded by 2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a.
