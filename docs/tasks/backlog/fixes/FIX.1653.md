---
id: "FIX.1653"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "Bug fix tickets"
verification: {"visual": "no crown inside hut 104736 north"}
topic_plan: "self"
fast_check: "a rule test of the placer found"
deep_check: "landing gate"
review: {"reviewer": "fresh reviewer FIX.1653", "day": "2026-12-24", "sha": "f72801f81c5e", "verdict": "land", "check": ["dressing_roofed_keep_out_smoke"], "source": "storage/topics/bugfixing-1223/review-1653.md", "topic": {}, "recorded_by": "8b106d6d-3a5f-5385-ba46-db3b17e390f5"}
implementers: ["8b106d6d-3a5f-5385-ba46-db3b17e390f5", "Bug fix tickets", "worker FIX.1653"]
stage: "handed-over"
branch: "fix/bugfixing-bake-b-1224@47237ae19ac86e7861a5bc8a9f7107eeb5536318"
worktree: "mume3d-bf-1653"
stage_note: "In the joint branch for the next bake with 17 other Bugfixing tickets. Gate on this tip (gate-joint-e.log): 16 of 16 smokes passed; red only test_door_fit (Bree's gate, House kit) and test_gate_lists (red on main too). After the bake: storage/topics/bugfixing-1223/joint-bake-branch.md."
assignment: {"session": "8b106d6d-3a5f-5385-ba46-db3b17e390f5", "name": "Bug fix tickets", "machine": "archalpha", "worktree": "mume3d-bf-1653", "branch": "fix/bugfixing-bake-b-1224@47237ae19ac86e7861a5bc8a9f7107eeb5536318", "started": "2026-12-24T18:31:51Z"}
---

# FIX.1653 — Crowns of trees outside come through the walls of a small house: hut 104736, north wall
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: No crown of a tree outside stands inside a roofed room; trees outside stay.
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- Hut 104736 has no leaves inside its walls, seen to the north.
- The placer that sets the tree is named, and the rule holds for every house drawn on the land; the trees that move or go are counted.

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

## Note 2026-12-24

Seen in the pictures of FIX.1637 (storage/rented/results/fix-1637-grass-in-houses-c-1224-1224-131139-2245877/pics/r104736-eyes0.png): two leafy crowns stand inside the hut at the top of the north wall's posts. Not traced: the placers known to work by side or cell and not by the drawn house are the baked side border trees (bake/edges/runs.py side_facts, bake/side_chunks/rows.py) and the laid room dressing (src/runtime/world/room_fill.gd). First find which one draws them. Wanted: no tree crown inside a roofed room; trees outside stay.

## Note 2026-12-24

Capture rooms: 104736

## Independent review 2026-12-24 · f72801f81c5e · fresh reviewer FIX.1653

- reviewer: fresh reviewer FIX.1653
- day: 2026-12-24
- sha: f72801f81c5e
- verdict: land
- check: dressing_roofed_keep_out_smoke
- source: storage/topics/bugfixing-1223/review-1653.md
- recorded_by: 8b106d6d-3a5f-5385-ba46-db3b17e390f5

## Note 2026-12-24

Finished for the next bake, in fix/bugfixing-bake-b-1224. Census: 313 trees dropped (157 full kit, 156 light), hut 104736 from 11 crowns to 0, 8 crowns left at 692 under 707 that end below the house, no worded tree room empties, +2.9% time. The house counts as one storey: a tree rooted above that span would be missed, none is known. After the bake look at 104736 north and 106412.
