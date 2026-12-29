---
id: "FIX.1576"
kind: "fix"
status: "done"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"measurement": "sides composed as hill land in rooms that are no hill, before and after"}
topic_plan: "self"
fast_check: "test_side_compose"
deep_check: "landing gate"
implementers: ["8b106d6d-3a5f-5385-ba46-db3b17e390f5", "Bug fix tickets"]
user_word: {"quote": "If the ticket is old, before the cave reshaping or during it - close.", "day": "2026-12-29", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-29"
---

# FIX.1576 — Side pieces still take a room named beside a hill as hill land
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: Side pieces and heights give one answer to whether a room is hill land.
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- hill_edge() in side_compose.py asks the owner land_hills.members_of(); a room named beside a hill and a hand's not_hill room are no hill there.
- The sides that change are counted and named, before and after.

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

## Found by the review of FIX.1385, 2026-12-23

Read, not proven: hill_edge() in bake/side_pieces/side_compose.py (line 465) searches a room's raw name for a hill word (lexicon.hill_name()). FIX.1385 made bake/surface/land_hills.py members_of() the owner of that fact: a name that puts the room beside a hill (Path along Some Hills, Foot of the Hills) and the hand's not_hill rooms are no hill. hill_edge() does not know either, so such a room's closed side is still composed as hill land (an earth bank instead of a cliff face, steep hillside pieces). It was so before FIX.1385. Outcome wanted: side pieces read the same answer as the heights, one owner. It changes which sides are drawn, so it needs a before/after count of the sides and pictures. Depends on FIX.1385 having landed.

## Note 2026-12-24

Parked without a change by the Bugfixing session, 2026-12-24. Two facts were mixed: 'the room is hill land' (owner land_hills.members_of()) and 'this side faces a hill' (owned by no step; hill_edge() in side_compose.py guesses it from the name). Measured by composing all sides in memory: reading only the owner's answer gave 8 better, 7 worse and 3 sides worse whose own words name the slope, of the sides judged; a sharper rule (name beside a hill and the side's sentence names a hill, or a drop of BANK_STEP) gave 4 better and 2 worse (110596 north, 14516 east). Not worth its code. Whoever takes it up needs an owner for 'this side faces a hill' from the land's heights. Evidence: <storage>/topics/bugfixing-1223/review-1576.md, b6-1576-rule2.py; the count of 128 in b6-1576-findings.md is wrong, it is 87.

## Closed as old 2026-12-29

Closed by the user's rule for faults reported before or during the cave reshaping (up to 26 Dec), not because a cure was proven. Not done: nothing planned. A fault seen again becomes a new ticket.

## Closed by the user, 2026-12-29

> If the ticket is old, before the cave reshaping or during it - close.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
