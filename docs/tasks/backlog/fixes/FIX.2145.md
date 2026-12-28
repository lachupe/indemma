---
id: "FIX.2145"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "Bugfixing"
verification: {"scenario": "8033 is shown unfound and found without a crash"}
topic_plan: "self"
fast_check: "a repeatable run, red first"
deep_check: "landing gate"
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-28", "sha": "0b921fc772a0", "verdict": "land", "check": ["far_levels_smoke"], "remaining": "The reviewer held only for the missing count of affected models and rooms and gave LAND if it is waived; the Bugfixing main session waived it on 2026-12-28: the cure sits in the one rule every such mesh passes, the count changes nothing about it", "source": "storage/topics/bugfixing-1224b/review-independent-101.md", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
stage: "handed-over"
branch: "fix/2145-crash-8033-1228@0b921fc772a0ed1c697c98f1a57022787bc6111b"
worktree: "mume3d-bf-2035"
stage_note: "No bake. Gate 4 of 5: red only the two bree_small checks of far_levels_smoke, red on main too (f46016c21b rebuilt the Bree model to 5.001 tall and left 3.8753 in data/props/imported_pieces.json)."
assignment: {"session": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-2035", "branch": "fix/2145-crash-8033-1228@0b921fc772a0ed1c697c98f1a57022787bc6111b", "started": "2026-12-28T07:29:29Z"}
---

# FIX.2145 — The game crashes (signal 11, main thread) when room 8033 is shown with its hidden way south unfound
## Goal and scope

Request: found while taking pictures for FIX.2084 on 27 and 28 Dec: the capture of 8033 looking south, unfound, dies every time.
Outcome: the piece or call that brings the engine down is named and cured where it arises, for every room it can hit.
Depends on: none
Constraints: prove the cause before changing code; no retry, delay or skipped room that only hides it. Not FIX.2129 (a pool thread in tile_store.gd section(); its trace differs).

Fact and owner: chosen with the cause.

## Acceptance

- The object or call that crashes is named with its proof (the same run with it left out survives, with it in dies).
- A repeatable run or test fails before the cure and passes after it.
- 8033 is shown from all four sides, unfound and found, without a crash.
- A count of the other rooms that carry the same fault.

## Validation

The failing picture run repeated, a smoke on the cause, the landing gate.

## Decisions and evidence

Three of three known runs died right after the 'rooms_ready' line of 8033 with the same trace: main thread, no GDScript frame, main+4746d59 <- main+4749a9f <- main+3ab74c7 <- main+3ad4a5c <- main+3b1717a <- main+3a9d9bd <- main loop. One of them is the base without FIX.2084's change. Logs, under storage/rented/results/: probe-bf2084base-1227-1227-221204-1795295, fix-2084-dragon-gap-1227-1227-212631-227190, fix-2084-dragon-gap-1227-1227-203142-2993583 (run.log each). Whether the played game dies there too, and whether it needs the unfound way, is not known.

## Handoff / resume

Updated: 2026-12-28 (CET)
Commit: none
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: nothing
Validation: none
Next action: find the crashing object
Blockers / unverified: none

## Decisions and evidence

28 Dec: main has it too. storage/rented/results/main-1228-005401-1168224 (picture run on main) died with the same trace at 8048, frame space:rivendell-2, after a second goto there, again right after 'rooms_ready' (108 pieces built). So the known places are 8033 and 8048; look first for what they share in the drawn Rivendell. The crash of fix-2003-black-wedge-1227-1227-225233-2809986 at 774 has another trace (shader warm-up, uninitialized RID) and is not this one. The other session's FIX.2129 cure does not cover it: that is a pool thread.

## Decisions and evidence

28 Dec: the played game dies too (goto 8031, goto 8033, camera to the south). Cause proven: FarLevels.with_levels() and GpuReadback.copy() give a drawn mesh new detail levels but keep the imported shadow mesh with fewer; Godot 4.7.2's shadow pass reads its level list out of bounds. Without those shadow meshes 8033 survived 3 of 3, 8048 and the played variant survived too. Cure under way: no shadow mesh with fewer levels is handed on. Run: storage/rented/results/probe-2145-crash-1228-1228-055514-1786681. Notes: storage/topics/bugfixing-1224b/2145-findings.md.

## Independent review 2026-12-28 · 0b921fc772a0 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-28
- sha: 0b921fc772a0
- verdict: land
- check: far_levels_smoke
- remaining: The reviewer held only for the missing count of affected models and rooms and gave LAND if it is waived; the Bugfixing main session waived it on 2026-12-28: the cure sits in the one rule every such mesh passes, the count changes nothing about it
- source: storage/topics/bugfixing-1224b/review-independent-101.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737
