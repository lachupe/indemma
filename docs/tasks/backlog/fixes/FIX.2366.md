---
id: "FIX.2366"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Ten map edits 1227"
requests: ["MAPEDIT.1578"]
verification: {"visual": "With the stair found, 5400 looking west shows the ramp and steps down to the door and no grass; unfound the floor is whole"}
topic_plan: "self"
fast_check: "tests/cave_open_floor_smoke.gd"
deep_check: "pictures of 5400 and 109557 unfound and found"
implementers: ["7c9c9544-631c-59f0-8b4a-404938212f80", "Ten map edits 1227"]
stage: "in-progress"
branch: "fix/2366-grass-in-cut-1230"
worktree: "mume3d-last-mapedits-1229"
stage_note: "starts when the worker on FIX.2333 is done"
assignment: {"session": "7c9c9544-631c-59f0-8b4a-404938212f80", "name": "Ten map edits 1227", "machine": "archalpha", "worktree": "mume3d-last-mapedits-1229", "branch": "fix/2366-grass-in-cut-1230", "started": "2026-12-29T23:46:19Z"}
---

# FIX.2366 — Grass shows through the open stair cut in 5400's floor once 5424's stair is found
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- With the stair found, 5400 looking west shows the ramp and steps down to the door, and no grass.
- With the stair unfound, 5400's floor is whole and nothing gives the stair away.
- 109557 over 109560 stays as it is now, unfound and found.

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

## Note 2026-12-30

Seen on main 39ef2040aa, room 5400 looking west with the stair found (space:a-hollow-ridge). A lit, flat grass surface fills the whole cut just under 5400's floor; the brick wall and the top of 5424's green door stand behind it. 109557 over 109560, the other such cut, is right. Suspected, not proven: the outside ground of the place's own surround (src/runtime/world/instance_surround.gd, the cell outside a way out) or its frame land reaches under 5400 and was hidden by the closed floor. Expected: no outside ground inside the cave rooms; the ramp and its steps are seen down to the door. Check with the views 5400 eyes 270 and 5400 orbit 90:1.1:26, unfound and found. Look for other cave places with the same ground under a floor.

## Validation

Capture rooms: 5400, 109557

## Note 2026-12-30

Handed over: fix/2366-grass-in-cut-1230 @ 3ecc142274, gate passed, review LAND. No pictures of 8143, 8154, 111535, 60839, 17671. The steps at 5400 are mostly hidden by the floor's lip in the picture; a lower view is still to be taken.

## Note 2027-01-01

Closing review 1 Jan on main b23d4ebf76: missing: the room seen low towards the stair in both states, after the cave mouths land (FIX.2308's followers touch the same land).
