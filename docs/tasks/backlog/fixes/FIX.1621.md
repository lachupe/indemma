---
id: "FIX.1621"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"visual": "110627 south shows grass, fence, trees and cliffs"}
topic_plan: "self"
fast_check: "a smoke of the rule found"
deep_check: "landing gate"
implementers: ["8b106d6d-3a5f-5385-ba46-db3b17e390f5", "Bug fix tickets", "Bugfixing"]
user_word: {"quote": "If the ticket is old, before the cave reshaping or during it - close.", "day": "2026-12-29", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-29"
---

# FIX.1621 — Seen from a house the pasture outside is an empty plain: no grass, fence, trees or cliffs (110627 south to 110430)
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: Seen from the house 110627, the pasture 110430 outside shows what it shows from within.
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- From 110627 looking south, 110430 shows its grass, fence, trees and cliffs.

## Validation

Capture rooms: 110627, 110430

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

## Note 2026-12-23

Seen 2026-12-23 in the FIX.1485 pictures (laptop storage/topics/stabilize-1223/pictures-1485, before.png and after.png; standing-outside.png shows 110430 with tall grass, fence, trees, cliffs). 12:30, clear, Enhanced, both before and after FIX.1485. Cause not looked for.

## Cause 2026-12-24

By reading code and data (findings: <storage>/topics/bugfixing-1223/b6-1621-findings.md): 110627 is its own instance frame (space:inside-a-farmhouse, display portal, front 110430 north). MapWindow draws one frame at a time, so 110430's plants, fence, trees and cliffs do not exist while the body is in the house; InstanceSurround draws only bare land and tufts in their place. No ADR asks for that. The cure draws about five rooms of the world around the front room while the body is in the instance: a second drawn frame, which SideDraw, MapFiller, ForestBand, RoomCliffs and the room ladder do not know. That is a feature with a cost in speed, not a small fix. Needs the user's decision.

## Closed as old 2026-12-29

Closed by the user's rule for faults reported before or during the cave reshaping (up to 26 Dec), not because a cure was proven. Not done: needs a user decision. A fault seen again becomes a new ticket.

## Closed by the user, 2026-12-29

> If the ticket is old, before the cave reshaping or during it - close.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
