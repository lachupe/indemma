---
id: "BAKE.215"
kind: "bake"
status: "done"
priority: "P2"
area: "bake"
renamed_from: []
owner: "unassigned"
verification: {"measurement": "On a story miss reduce repeated initial solves while preserving all ordered height outputs and each floor adjustment."}
topic_plan: "self"
fast_check: "tests/test_window_problem.py, tests/test_window_pieces.py and tests/test_story_cache.py for changed shifts, a stale input and mixed hits"
deep_check: "Compare cold and resumed passes, dependencies, shifts and ground.bin. Measure elapsed time, memory and worker transfer."
implementers: ["01a2af9c-ef8c-7b53-ac10-5eaf4ee8c18d", "Performance height reduction"]
landed: "d175ab38db36 2026-12-27"
landed_work: "d175ab38db36"
review: {"reviewer": "review215", "model": "gpt-6.3-astra", "day": "2026-12-26", "sha": "d175ab38db36", "verdict": "land", "check": ["test_window_problem.py", "test_window_pieces.py", "test_warm_read_back.py", "test_heights_step.py", "test_story_cache.py"], "measured": "Final tip live window 2,-2 fresh 34.965 CPU s to 7.993 reused. Block 1,0 0.556 to 0.109. Matched stored outputs, dependency and code records.", "remaining": "Package verify 11 instead of 33 initial solves, identical shifts, ground.bin, changed sets, cold and resumed elapsed including transfers, memory and warm cost.", "source": "<storage>/topics/performance-laptop-1226/build345/review215.md", "topic": {}, "recorded_by": "01a2af9c-ef8c-7b53-ac10-5eaf4ee8c18d", "landed": "d175ab38db36 2026-12-27"}
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# BAKE.215 — Reuse the initial room heights across matching windows of step 5h
## Goal and scope

The user asked “Go on, study 3, 4 and 5 in parallel” on 2026-12-26. Study 3 suggests reusing the
first room solve within one invocation on a story cache miss. This is a proposal. BAKE.156 covers
window keys and explicitly leaves this out. Check BAKE.153 for stage ownership and BAKE.162 for
the removed area report. Follow ADRs 0291 and 0466.

Keep `bake/land/window_solve.py:solve` and `room_heights.py:room_heights` as the single calculation.
Keep each pass's existing full-result lookup first. On a miss, consider a detached snapshot of all
four initial results, before any story changes. Reuse it only for the same block with identical
inputs except shifts, including the code, kernel, switches and file reads. Preserve recorded
dependencies on reuse. Return clean mutable state for each adjustment. Avoid a new on-disk cache.

## Acceptance

- With all 11 blocks missing on three passes and only shifts varying, run 11 initial solves
  instead of 33. A story hit still skips both trials. Do not retain snapshots for the last pass.
- A change outside shifts, a new code or data dependency, or a stale snapshot forces fresh work.
  Preserve all adjustment passes, their order, quantization and each separate land calculation.
- Compare ordered window payloads, recorded reads, changed sets, shifts and final ground bytes
  across one and multiple workers. Retain the change only for a repeatable net elapsed gain
  including serialization and worker transfer. Report peak memory and warm-path cost.

## Validation

Exercise mixed hits, a shift-only change and a changed non-shift input in tests/test_window_problem.py,
tests/test_window_pieces.py, tests/test_heights_step.py and tests/test_story_cache.py. Compare cold
and resumed package runs on the same inputs.

## Decisions and evidence

All 11 windows had identical initial heights in three stored passes. Only shifts changed among
68 input signatures, while every final height dictionary changed. The previous run spent 50.3 s
in the two later worker pools combined, including other work. That is an upper bound for
removing duplicated solve work in those pools. See the Performance plan and the Arch evidence
in `storage/topics/performance-laptop-1226/study345/height/`, plus `profile.py` and `profile.log`
one directory up. On block 2,-2 the first trial took 29.58 CPU s with capture and 6.54 s from
the snapshot. Both reproduced the stored payload.

On the same block with the final pass's actual shifts from story cache 670fa3633685,
all input signatures matched the stored final window. Reusing the first trial's snapshot took
6.47 CPU s versus 23.80 s fresh. Both matched each other and the stored final result byte for
byte. See `verify.py` and `verify.log` on Arch. This isolates one block, excluding preparation
and worker transfer. The whole harness peaked at 2,153,996 KiB. No full bake ran.

## Handoff / resume

Study only. Next measure the parent transfer and dependency tracking on the package code.

## Independent review 2026-12-26 · d175ab38db36 · review215

- reviewer: review215
- model: gpt-6.3-astra
- day: 2026-12-26
- sha: d175ab38db36
- verdict: land
- check: test_window_problem.py, test_window_pieces.py, test_warm_read_back.py, test_heights_step.py, test_story_cache.py
- measured: Final tip live window 2,-2 fresh 34.965 CPU s to 7.993 reused. Block 1,0 0.556 to 0.109. Matched stored outputs, dependency and code records.
- remaining: Package verify 11 instead of 33 initial solves, identical shifts, ground.bin, changed sets, cold and resumed elapsed including transfers, memory and warm cost.
- source: <storage>/topics/performance-laptop-1226/build345/review215.md
- recorded_by: 01a2af9c-ef8c-7b53-ac10-5eaf4ee8c18d

## Implementation and live window replay, 2026-12-26

At d175ab38db, 171 combined and 105 final focused tests passed. Arch build345/live215-final.log under storage/topics/performance-laptop-1226 shows exact first trial and final stored bytes and reads for two fresh map windows, and matching final code sets with and without reuse. Final solve CPU fresh to reused 0.556 to 0.109 s for 1,0 and 34.965 to 7.993 s for 2,-2. An earlier run was 24.849 to 5.235 s for the large window. Arch was busy. Transferred snapshots measured 162254 and 2171665 bytes. This excludes real worker scheduling. A diagnostic that pickled the entire input changed story ordering on both baseline and branch, so the accepted probe uses live prepared inputs. Guard added for changing source and for closing the record on worker failure. Full comparison of step 5h remains with the package.

## Note 2026-12-27

The live bake solved 11 initial heights and reused 22 (three passes: 11 computed and 0 reused, then twice 0 computed and 11 reused), where 33 were solved before: the acceptance count is met. Step 5h took 137.4 s against 144.4 s the night before, so the gain in wall time is small. Source: <storage>/packages/nb2-1226 (tonight's bake, landed afe17b05de) against <storage>/packages/nb2256 (the bake of 2026-12-26), same machine. Not a controlled comparison: other changes landed in between and the inputs differ. Still open: identical ground bytes and peak memory not compared on this package.

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
