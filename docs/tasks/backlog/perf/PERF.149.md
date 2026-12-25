---
id: "PERF.149"
kind: "perf"
status: "done"
priority: "P1"
area: "perf"
renamed_from: []
owner: "unassigned"
verification: {"measurement": "no other bucket above 1 ms average over a play-walk sample; frame 0 and a disk-wait frame name their owners", "scenario": "Laptop play walk after Loading, frame log read back"}
topic_plan: "docs/plan/loading-track.md"
fast_check: "smoke on the frame log owner list"
deep_check: "laptop or arch play walk, frame log read back"
user_word: {"quote": "Close all of this", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# PERF.149 — Main-thread work in the before.other and after.other frame buckets has no owner name
## Goal and scope

Request: the user, 2026-12-17, about the laptop run: "Basically it was lagging a lot, still. Took some 10-20 seconds untol every detail loaded. Froze quite a bit". Found in storage/perf/laptop-run-2026-12-17-2123.md (laptop, main 65f370d5d1, Godot 4.7.2, Intel ARL iGPU, vulkan/mobile, balanced power).
Outcome: The frame log attributes the main-thread work now counted as before.other and after.other to named owners. Excluded: making the work faster (file what each turns out to be as its own ticket).
Depends on: Related: PERF.127 (the models step), FIX.1236 (late sound reads), PERF.131 (laptop probes).
Constraints: ADR 0404 (preload everything at Loading); ADR 0019 (remove the cause, do not hide the number).

Fact and owner: none

## Acceptance

- Over a laptop sample like the 449 frames of the run (before.other 2.8 s, after.other 2.8 s), no "other" bucket exceeds 1 ms average per frame; the frame log names an owner for the rest.
- Frame 0 (before.other 2310 ms) and a frame like 703 (before.other 1229 ms with a disk wait) each show their work under named owners.
- Then file what the named owners turn out to be (one ticket each, with the frame numbers and ms).
- Failure case: moving the time into another catch-all bucket, or raising the 1 ms bar, does not count.

## Validation

Fast: a smoke that the frame log's owner list has no catch-all holding more than 1 ms average on a recorded sample. Deep: a laptop (or arch) play walk with the frame log read back, before and after.

## Decisions and evidence

- Laptop run, sample frames 2202-2784 (449 frames): before.other 2.8 s and after.other 2.8 s; frame 0 before.other 2310 ms, frame 703 before.other 1229 ms with a disk wait; frame 2585 before.other 106 ms.
- Decided by the user, 2026-12-17: "Laptop has 32Gb, throw in more preloads, i guess." RAM may be traded for preloading on both machines (the laptop has 32 GB; this run used 6.6 GB RSS). Preloading more at Loading is the preferred cure.

## Handoff / resume

Updated: 2026-12-17 (UTC)
Commit: records/laptop-run-1217
Implemented: none (record only)
Validation: none yet
Next action: Find where the frame log opens before.other and after.other (the frame owner accounting) and split them into named owners.
Blockers / unverified: none

## Refresh 2026-12-22

Landed 2026-12-19: 1b5d9eee90, 16 named scopes. "none (record only)" is older. Open: one laptop frame log without a nameless owner, the named check (tests/frame_budget_smoke.gd). Reviewed before landing (the record did not say so): PASS (status board, 2026-12-19).

## Audit 2026-12-22

The text is out of date: the work it asks for has landed. Evidence in <storage>/topics/ux-review-1221/hud-perf-study.md, the ticket table. What is still open is said there.

## Closed by the user, 2026-12-25

> Close all of this

Source: in chat to Orga Small, 2026-12-25. Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
