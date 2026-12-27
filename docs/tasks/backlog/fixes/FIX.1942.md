---
id: "FIX.1942"
kind: "fix"
status: "open"
priority: "P1"
track: "Hardening"
area: "fix"
renamed_from: []
owner: "Online game performance"
worker_size: "small"
verification: {"live": "Walking the Blue Mountains halls online with people about, no step freezes"}
topic_plan: "self"
fast_check: "crowd_smoke"
deep_check: "long_frames_probe --live --crowd=4 through the halls"
review: {"reviewer": "indemma-fixer review aafd8a31", "model": "sonnet-5.5", "day": "2026-12-26", "sha": "3871dfdc1d65", "verdict": "land", "check": ["crowd_smoke"], "remaining": "Live walk in the Blue Mountains halls online; the full 50-size search still runs where a floor truly cannot hold its people", "source": "<storage>/perf/online-bm-1226/review-fix-1942.md", "topic": {}, "recorded_by": "870c8649-0c73-5a63-b5e2-79e2cf91247b"}
implementers: ["870c8649-0c73-5a63-b5e2-79e2cf91247b", "Online game performance", "Online game performance session"]
stage: "handed-over"
branch: "fix/step-crowd-layout-1226@3871dfdc1d"
worktree: "mume3d-step-crowd-1226"
stage_note: "Reviewed (land), landing gate passed on the tip, no bake; live walk in the halls still due"
assignment: {"session": "870c8649-0c73-5a63-b5e2-79e2cf91247b", "name": "Online game performance", "machine": "archalpha", "worktree": "mume3d-step-crowd-1226", "branch": "fix/step-crowd-layout-1226@3871dfdc1d", "started": "2026-12-26T19:48:05Z"}
---

# FIX.1942 — Every step into a room with people in it freezes the game 1-3 s in the Blue Mountains halls: the crowd is laid out on the last room's floor first
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- A step into a room with people in it lays the crowd out once, on that room's floor: no layout between set_anchor/set_spots/set_room_scale and set_viewer (tests/crowd_smoke.gd next_room_laid_once, red without RoomOccupants.await_floor()).
- Measured headless, one person, Blue Mountains halls: 1692-2861 ms a step before, 15-66 ms after the first step (<storage>/perf/online-bm-1226/).
- Released 0.4.0-0.4.2 players are affected; live check in the halls online is still due.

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

## Note 2026-12-26

A player's report through the user, 2026-12-26: 200 fps but 2-3 s lag from room to room in the Blue Mountains, online. In 0.4.0, 0.4.1 and 0.4.2 (8183a298c5 brought the 50 crowd sizes). Cause: Navigator.place_people() called set_spots() and set_room_scale() before set_viewer() gave the new floor. Fix on fix/step-crowd-layout-1226: RoomOccupants.await_floor(). Measured on the test machine, headless, one person: 1692-2861 ms a step before, 15-165 ms after. Green: crowd, notables, group_figures, occupant_spots, crowd_wells smokes. Still due: independent review, landing gate, a live look. Evidence: <storage>/perf/online-bm-1226/.

## Independent review 2026-12-26 · 3871dfdc1d65 · indemma-fixer review aafd8a31

- reviewer: indemma-fixer review aafd8a31
- model: sonnet-5.5
- day: 2026-12-26
- sha: 3871dfdc1d65
- verdict: land
- check: crowd_smoke
- remaining: Live walk in the Blue Mountains halls online; the full 50-size search still runs where a floor truly cannot hold its people
- source: <storage>/perf/online-bm-1226/review-fix-1942.md
- recorded_by: 870c8649-0c73-5a63-b5e2-79e2cf91247b

## Live check 2026-12-26

By session Mume lag in Blue Mountain, laptop, the user walking the Blue Mountains halls online, 28ba318a07 plus this branch's two source files: step.people 0.5-1.8 ms over 19 logged steps (before, same evening: 1212-1629 ms); whole step frames into the peopled room 204-236 ms (before 1486-2118 ms). No freeze.

## Audit against git 2026-12-27

Checked against git: 3871dfdc1d (fix/step-crowd-layout-1226) is part of origin/main da3e28cd31, so the stage handed-over was out of date and is cleared. The landing left it because it settles only `Fixes:` trailers. The ticket stays open: its acceptance is still to be judged. It was with Online game performance, who can pick it up again for what is left. Its last stage note was: Reviewed (land), landing gate passed on the tip, no bake; live walk in the halls still due
