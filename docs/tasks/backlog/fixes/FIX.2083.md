---
id: "FIX.2083"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "Bugfixing"
verification: {"scenario": "the acceptance lines hold in pictures of the named rooms"}
topic_plan: "self"
fast_check: "a test red before the cure"
deep_check: "landing gate"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
stage: "in-progress"
branch: "fix/2084-dragon-gap-1227"
worktree: "mume3d-bf-2035"
assignment: {"session": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-2035", "branch": "fix/2084-dragon-gap-1227", "started": "2026-12-27T14:16:28Z"}
---

# FIX.2083 — Covered secret ways: the kit's own gate piece still stands round the closed wall (8031 north, 8033 south; up to 550 covered ways)
## Goal and scope

Request: found by review 76 of FIX.1983 (storage/topics/bugfixing-1224b/review-independent-76.md). Lead: the role kit_door is not in FRAME_ROLES (side_frame.py, side_draw.gd), so concealed_frames holds 2 of up to 550. Not seen in a picture yet.
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- With discovery on and the way unfound, no gate, frame or doorway piece of the wall kit stands at a covered way; the wall looks like the wall beside it (ADR 0504). Found, the piece stands as today.
- Pictures of 8031 north and 8033 south, unfound and found; the covered ways with a laid gate piece are counted before and after.
- city_ring.lay_side(): a concealed low wall the ring lays gets its run, never a bare gap (none today; cure the condition, no room list).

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

## Decisions and evidence

Ten unfound pictures (storage/topics/bugfixing-1224b/seen-2083-sheet.png): only 3895 south clearly shows a frame (two free pillars); 8031 north and 8033 south show a whole wall. 550 counts rows, not faults; the rule is to be limited to the kinds that really stand.

## Decisions and evidence

Clear case from the laptop session (27 Dec, pictures there: /home/db/mume/storage/bugfix-1226/2040-pics/before/a34061e-unfound.png, a34061e-found.png): 34061 west, unfound, an open dark doorway with its full dwarven frame stands at the lower floor, and the upper room's door hangs free 4.6 up in the vault, found and unfound alike. secret_a and covered_a true, secret_b false. Found is right below. 96001 east unfound is a plain wall.

## Decisions and evidence

28 Dec: no code of its own. FIX.2084 (in main 57462a6cf2) restored the kit cover in HouseDoor.in_whole_wall, which closes the wall whoever draws the door. Counted before it: a gate piece on 247 of 374 closed kit edges before closing, 0 after; 29 more close under the restored line by reading the code, not probed again. Pictures: 8031 north and 8033 south unfound a whole wall, found gate and door; 34061 west a whole wall. Not covered: 11492 east (no wall laid from that room, not pictured); 174 shell-covered faces, rock stands before the gate in the five pictured. Source: storage/topics/bugfixing-1224b/2083-findings.md
