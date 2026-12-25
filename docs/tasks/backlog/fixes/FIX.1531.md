---
id: "FIX.1531"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
implementers: ["House kit"]
review: {"reviewer": "agent a669954669be1d1bd", "day": "2026-12-24", "sha": "b0bf5cc589", "verdict": "land", "check": ["test_edges_houses.py"], "source": "storage/topics/feat-633/review-43/claude-1221/review-after-bake-closing-1224.md", "topic": {}, "recorded_by": "1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a"}
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# FIX.1531 — Spider web tunnels in the tree tops get a house roof (42 rooms)
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- <Each requested result and how to observe it.>
- <Compatibility requirement when relevant.>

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

## Note 2026-12-22

2026-12-22 20:05 coordinator: bake1300 lands with 9 of these rooms (107107 108048 108049 108051 108064 108065 108068 108069 108073) on House kit's old-roof list (test_house_drawers_ratchet, fix/bake1300-roof-record-1222 @ e2ee312b5d) by the user's 'land it' (~19:55). Real fault: spider web tunnels get a house roof. Cure @ bf8aff15a0 goes into the next bake (with House kit B found.json refresh); after it the 9 leave the list (lower the ratchet). The other 3 (5995, 103028, 112597) are real houses.

## Note 2026-12-22

Correction 20:10 (House kit f25ee9cf25f5): the right cure is in pkg/house-b-1222 @ d10e0bc361 (rooms up a tree only, found tool twin mended); bf8aff15a0 is outdated. Next bake holds for B.

## Independent review 2026-12-24 · b0bf5cc589 · agent a669954669be1d1bd

- reviewer: agent a669954669be1d1bd
- day: 2026-12-24
- sha: b0bf5cc589
- verdict: land
- check: test_edges_houses.py
- source: storage/topics/feat-633/review-43/claude-1221/review-after-bake-closing-1224.md
- recorded_by: 1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
