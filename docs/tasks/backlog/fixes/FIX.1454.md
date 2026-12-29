---
id: "FIX.1454"
kind: "fix"
status: "done"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"measurement": "heights of 21924, 106065 and the four stacked rooms, before and after"}
topic_plan: "self"
fast_check: "test_ground_model"
deep_check: "landing gate"
implementers: ["8b106d6d-3a5f-5385-ba46-db3b17e390f5", "Bug fix tickets"]
user_word: {"quote": "If the ticket is old, before the cave reshaping or during it - close.", "day": "2026-12-29", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-29"
---

# FIX.1454 — Rope bridge 21924 ignores its storey, and 106065 with four more stacked rooms has nothing under it
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: a hanging bridge or stacked room with no room under it takes its height by the same rule as its like, from its storey or its banks.
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- Rope bridge 21924 hangs at the height its storey and its banks give it.
- 106065 and the four other stacked rooms with nothing under them are named, each with its height before and after or the reason it stays.
- Every room whose height changes is counted.

## Validation

- `test_ground_model`: a made-up bridge a storey up with no room under it takes the height of its storey.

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

## Found 2026-12-22 (Big Stabilization)

Left out of FIX.1354 on purpose (no room under them to measure from). From ADVICE2.md.

## Note 2026-12-24

2026-12-24, reading only, nothing built (storage/topics/bugfixing-1223/b6-1454-findings.md). 21924 stands right in heights.json (13.94 between banks 15.87 and 13.48); only its `fixed` height and surface plate are stale (11.34, settled at storey 0), a deck-end fault held in count_bands.json. Whether the game draws the bridge by the row or by the plate is not proven. 108052, 109137 and 12932 stand right. 106065 (6.1 drop to 106063) and 109014 (4.5 drop to 109015) are a ridge stacked by hand lines HS.25 and HS.26 and want hand heights. Both halves need what FIX.1663 needs: a storey room's floor written back into `fixed` and its plate after seating. Parked with it. The check named above (test_ground_model) is wrong: the owner of room.floor is bake/land/story.py.

## Closed as old 2026-12-29

Closed by the user's rule for faults reported before or during the cave reshaping (up to 26 Dec), not because a cure was proven. Not done: rope bridge 21924 height, waits FIX.1663. A fault seen again becomes a new ticket.

## Closed by the user, 2026-12-29

> If the ticket is old, before the cave reshaping or during it - close.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
