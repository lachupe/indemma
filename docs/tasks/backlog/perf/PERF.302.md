---
id: "PERF.302"
kind: "perf"
status: "done"
priority: "P2"
area: "perf"
renamed_from: []
owner: "unassigned"
fast_check: "texture_stream_smoke"
deep_check: "Mobile Minimum and Laptop route with a shared RAM budget and visible character"
verification: {"measurement": "Minimum and Laptop route has no model reads after Play and visible Medium character"}
topic_plan: "self"
implementers: ["01a2b85e-2842-7393-99ff-124011f30669", "GPU budgets"]
landed: "2899c5cc3bfa 2026-12-28"
landed_work: "45819ec600b8"
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# PERF.302 — Reduce startup reads and preparation on shared-memory machines while preserving nearby models
## Goal and scope

Request from the user on 28 December 2026

> Let's go ahead with all four. Please align with the other session. Let's aim for comfortable performance on 16 GB RAM with integrated graphics, keeping visible characters at Medium and avoiding loading stalls.

Build on PERF.292 and PERF.278. Keep ADRs 0469, 0573 and 0575. Owners are model.texture_stream in TextureStream and performance.switches in PerformanceSwitches.

## Acceptance

- Read only the required scenery mip levels where supported and preserve character and painting detail.
- Avoid preparation for disabled effects while preserving live controls and explicit choices.
- Scale room preparation on shared RAM and keep nearby rooms and models ready.

## Validation

Use texture_stream_smoke and a rendered Minimum and Laptop route. Check the visible player, model reads after Play and movement times.

## Decisions and evidence

The user asked whether graphics changes still work. Keep live controls and existing restart indications.

## Handoff / resume

Implementation in progress.

## Rendered evidence

Rendered c7de62bf6f Mobile 1280x800, storage/rented/results/perf-shared-start-1228-1228-124949-3696379. Simulated 16 GiB texture budget and 2.5 GiB available, launcher Auto skip of whole preparation, 435/3102 tiles prepared. Minimum/Laptop/Full peaks 1791/1807/2392 MiB Godot, RSS 12173/12297/14353 MiB, skipped 924953984/851643456/0 bytes. Medium 2048 in two frames and zero model reads after Play for all three. Peak replacement 711/705/1009 us by character check, 4/5 late settles, no frame >250ms during tour. Not an Intel test. No real swap so physical pressure verdict remains open. Merged release worker safety 084584f5c2 after this run. Independent reviews review302.md and review302high.md in storage/topics/gpu-buffers-1227, corrected test key and comments.

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
