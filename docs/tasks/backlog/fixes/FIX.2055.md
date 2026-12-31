---
id: "FIX.2055"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Bugfixing"
verification: {"scenario": "the acceptance lines hold in pictures of the named rooms"}
topic_plan: "self"
fast_check: "a test red before the cure"
deep_check: "landing gate"
implementers: ["2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
stage: "in-progress"
branch: "fix/doorway-sides-0101"
worktree: "mume3d-bf-1784"
stage_note: "Brief o9-doorways"
assignment: {"session": "2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-1784", "branch": "fix/doorway-sides-0101", "started": "2026-12-31T21:38:52Z"}
---

# FIX.2055 — Ordinary ways into a separately drawn place without any door or doorway in sight (105522 north, 108548 east and four more), and a single arch at 4598 north
## Goal and scope

Request: found by the count for FIX.2036.
Outcome: 105522 north, 108548 east, 12343 north, 113066 west, 99028 west, 113321 east show neither a door nor a doorway; 4598 north is a free-standing single arch, against ADR 0427 ("Never put a single archway anywhere"). 20 more show a bare opening: listed in storage/topics/bugfixing-1224b/2036-findings.md, to be judged by their words.

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- At the six ways a door, a doorway or an open passage that fits the room's words is seen from the room.
- No single arch stands at 4598 north; counted over the map that no other does.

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

Same root as part 2 of FIX.2036 (the outside face of an ordinary way into a model place gets no seat): both are cured by one rule on one branch, fix/2036-door-seat-1227. 113321 east and 4598 north have another cause and stay to be explained. See storage/topics/bugfixing-1224b/2055-findings.md.

## Note 2026-12-30

Still so on main dd87acf460: no door or doorway at 105522 north and 108548 east (caves-sheet-0.jpg).

## Note 2027-01-01

1 Jan 2027: 113066 west and 99028 west carry their field gate since FIX.2036 landed; 113321 east and 4598 north have no exit there (FIX.2041), 4598 is no lone arch in the data: full wall on both sides. Left: 105522 north, 108548 east, 12343 north use the model's own doorway; whether it is seen from the room needs one picture each, joined into the run of fix/client-bundle-0101 (views: storage/topics/bugfixing-1230/o9-doorways/doorway.views).
