---
id: "FIX.2041"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "no doorway from the side without an exit, in pictures of 34378 and 119770"}
topic_plan: "self"
fast_check: "tests/test_side_kits.py"
deep_check: "landing gate"
implementers: ["2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
user_word: {"quote": "Close", "day": "2027-01-01", "source": "chat with the Bugfixing session, in answer to: May I close FIX.2041 and leave those 43 doorways as they are?", "recorded_by": "2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a"}
closed: "2027-01-01"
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

## Note 2027-01-01

1 Jan 2027: counted: 434 level one-way sides, 43 of them show a doorway frame to the room without the exit (27 one shared wall, 16 own wall). ADR 0502 (from 0044, decided by the user) says: One-way exits stay as they are, with no new look or piece. A plain wall on that face would be such a new look, and whoever walks the one way would come out of a wall. So nothing is built; proposed to the user: close it. Table: storage/topics/bugfixing-1230/o9-doorways/one-way-sides.md

## Closed by the user, 2027-01-01

> Close

Source: chat with the Bugfixing session, in answer to: May I close FIX.2041 and leave those 43 doorways as they are?. Recorded by 2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a.
