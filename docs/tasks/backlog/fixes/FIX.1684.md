---
id: "FIX.1684"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Performance"
verification: {"scenario": "After Loading, drawing a cave or a mural on rock reads no picture from disk"}
topic_plan: "self"
fast_check: "kit_load_smoke"
deep_check: "the next laptop session: no mural in models_late, no disk wait in the first cave frame"
implementers: ["Performance", "bf7ef7b4-52fd-55ff-9c0e-b1ce70bfeb40"]
stage: "in-progress"
branch: "fix/pictures-before-play-1225"
worktree: "mume3d-pictures1684"
assignment: {"session": "bf7ef7b4-52fd-55ff-9c0e-b1ce70bfeb40", "name": "Performance", "machine": "archalpha", "worktree": "mume3d-pictures1684", "branch": "fix/pictures-before-play-1225", "started": "2026-12-25T00:56:26Z"}
---

# FIX.1684 — Mural rock pictures are read after the Loading step: missing from the preload list
## Goal and scope

Request: the laptop's start logs of 2026-12-24 and 12-25 (models_late: murals read after Play opened); widened by Performance on 2026-12-25 to the cave stone and rock pictures, the same gap, after the user reported stutter in a cave.
Outcome: Loading reads every picture the caves, rocks and murals on rock use, and keeps it. Not here: other disk waits in play (kit.poll, fill.warm, after.other), the game in swap.
Depends on: none
Constraints: ADR 0469 rules 1 to 3 (everything the world uses is in before Play and kept).

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- `ModelPreload.listed()` holds every picture of `CaveShellDraw.pictures()`, `RockMass.pictures()` and `CaveWallArt.pictures()`.
- In the next laptop session no mural is named in `models_late`, and the first cave frame waits on no disk read of these pictures.

## Validation

<Use tools/task_index.py route to link topic acceptance, a fast regression test and deeper coverage or its rationale.
Name the actual checks for this ticket and any required visual or live follow-up.
For test-only proof list exact Python test filenames or smoke names here. Keep unrelated checks outside this section.>

## Decisions and evidence

- Logs: `<storage>/perf/bree-1225/`. Frame 3924 of the 01:38 start (12-25 01:43:33): 1,408 ms, cave_shell 1,135 ms, 1,124 ms of disk wait on the main thread. `CaveShellDraw.stone_arrays()` reads two files of 22 MB with `load()` there and no list named them: the likely cause, by reading, not proven by the log.

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>
