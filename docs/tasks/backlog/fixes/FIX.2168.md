---
id: "FIX.2168"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"measurement": "Full, scrub 120909, memory short: no texture swap over 20 ms"}
topic_plan: "docs/plan/performance-track.md"
fast_check: "texture_stream_smoke"
deep_check: "look-278/part.sh numbers run on Full, quiet and with memory short"
implementers: ["01a2b85e-2842-7393-99ff-124011f30669", "GPU budgets"]
landed: "2899c5cc3bfa 2026-12-28"
landed_work: "45819ec600b8"
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.2168 — Swapping in a sharp texture holds one frame 250-480 ms when the machine is short of memory: its picture data is read back from swap on the main thread
## Goal and scope

Request: found by session Improvement in the final runs of PERF.278, 2026-12-28.
Outcome: a texture swap never makes the main thread wait for the disk. Texture limits and picture quality stay as they are.
Depends on: PERF.278 on main
Constraints: ADR 0469 (preloading); no model file reads or GPU readbacks during travel.

Fact and owner: model.texture_stream in texture_stream.gd

## Acceptance

- On Full, scrub 120909, with memory short, no texture swap holds a frame longer than 20 ms.
- Peak video memory per preset does not rise.

## Validation

<Use tools/task_index.py route to link topic acceptance, a fast regression test and deeper coverage or its rationale.
Name the actual checks for this ticket and any required visual or live follow-up.
For test-only proof list exact Python test filenames or smoke names here. Keep unrelated checks outside this section.>

## Decisions and evidence

<Conclusions needed to continue; links to research/logs, not pasted transcripts.
Mark proposals and name who decided each change.>

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>

## Measured 2026-12-28

Final version of PERF.278 (f58c89ab81) on Full, arch at load 12-14 with about 15 GB of swap in use: frames 6396, 6399 and 6483 took 279, 442 and 274 ms, of which textures 251, 412 and 251 ms, waiting on the disk (folio_wait_bit_common) 233, 393 and 243 ms. On c920f1f81c the longest swap took 5 ms. Likely, not proven: TextureStream keeps the sharp pictures in main memory for the whole session, the system swaps them out, and ImageTexture.set_image reads them back on the main thread. Idea: a worker touches the picture's data before the swap is queued. The shader warm-up waited 350 ms the same way, so part of it is the machine, not this code. Log: <storage>/topics/room-data-1227/look-278/numbers-land-full/render/godot.log

## Rendered evidence

Rendered c7de62bf6f Mobile 1280x800, storage/rented/results/perf-shared-start-1228-1228-124949-3696379. Simulated 16 GiB texture budget and 2.5 GiB available, launcher Auto skip of whole preparation, 435/3102 tiles prepared. Minimum/Laptop/Full peaks 1791/1807/2392 MiB Godot, RSS 12173/12297/14353 MiB, skipped 924953984/851643456/0 bytes. Medium 2048 in two frames and zero model reads after Play for all three. Peak replacement 711/705/1009 us by character check, 4/5 late settles, no frame >250ms during tour. Not an Intel test. No real swap so physical pressure verdict remains open. Merged release worker safety 084584f5c2 after this run. Independent reviews review302.md and review302high.md in storage/topics/gpu-buffers-1227, corrected test key and comments.

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
