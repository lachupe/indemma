---
id: "FIX.2041"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Bugfixing"
verification: {"scenario": "no doorway from the side without an exit, in pictures of 34378 and 119770"}
topic_plan: "self"
fast_check: "tests/test_side_kits.py"
deep_check: "landing gate"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
stage: "in-progress"
branch: "fix/2070-inner-lining-1227"
worktree: "mume3d-bf-1770"
assignment: {"session": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-1770", "branch": "fix/2070-inner-lining-1227", "started": "2026-12-27T18:02:49Z"}
---

# FIX.2041 — A doorway shows on the side of a room that has no exit there (34378 to 34341, 119770 to 101339)
## Goal and scope

Request: a doorway drawn for a room that has no exit on that side; the neighbour's one-way exit leads there. Same root as FIX.2070.
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- 34378 toward 34341 and 119770 toward 101339 show no doorway from the side that has no exit, unless its words name one.
- The one-way doorways of the whole map are counted and two are looked at; the rule fits the one-way doors of FIX.1778.
- The room that has the exit still shows its doorway.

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

## Found while doing FIX.2034

2026-12-27, session wall-gaps. The map has an exit only from 34341 and only from 101339; the doorway is drawn for both faces, before and after FIX.2034. Read from the pieces, not seen in the game. First count one-way doorways over the whole map and look at two; ask whether a one-way exit should show a closed wall from the far side (compare the rule for one-way exit doors in FIX.1778).

## Decisions and evidence

4598 north (Ruins of a Citadel) belongs to this group: a round arch stands open there although 4598 has no exit north; it is drawn from the one-way exit of 4599. Its only way on, to the Crypts in the east, is hidden. Picture: storage/rented/results/probe-2036-seat-pictures-1227-1227-193106-1681780/4598n-eyes.png
