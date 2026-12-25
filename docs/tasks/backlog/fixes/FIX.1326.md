---
id: "FIX.1326"
kind: "fix"
status: "done"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "no hand road style of the map draws nothing without a receipt saying why"}
topic_plan: "self"
fast_check: "test_hand_receipts"
deep_check: "landing gate"
implementers: ["8b106d6d-3a5f-5385-ba46-db3b17e390f5", "Bug fix tickets", "worker FIX.1326"]
landed: "fe89a73e2b63 2026-12-25"
landed_work: "47237ae19ac8"
review: {"reviewer": "fresh reviewer FIX.1326", "day": "2026-12-24", "sha": "fe89a73e2b63", "verdict": "land", "check": ["test_hand_receipts.py"], "source": "<storage>/topics/bugfixing-1223/review-1326.md", "topic": {}, "recorded_by": "8b106d6d-3a5f-5385-ba46-db3b17e390f5", "landed": "fe89a73e2b63 2026-12-25"}
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# FIX.1326 — A hand's paved road style at 5635 and 5637 draws nothing: no exit of either room is a road
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: The hand's paved road style at 5635 and 5637 either shows or is gone, by what the hand and the words meant.
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- It is known who wrote the two lines, for which request, and what the rooms' words say.
- The lines mean something the map draws, or they are removed with the reason; the receipt no longer reads waiting.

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

## Evidence 2026-12-21

Found by the stabilization batch of 2026-12-21; evidence and the adviser's reading in <storage>/topics/stabilize-1221/plans/FIX.1297.md. Its receipt will read waiting: no side of the room is a road. Decide whether the hand line meant a street or should go.

## Who, why and the decision 2026-12-24

The two road_style lines came with MAPEDIT.16 (spec tools/place_by_hand/lastbridge_fort.json, commits aed458f614 and da78cf46be). No user word found asks for paving; it was a session's reading. 5635's words name boards as the floor, 5637's name none. Both rooms' ways lead only to indoor rooms without a road, so the style is never read; removed from spec, layer and applied list on fix/1326-hand-road-style-1224 @ fe89a73e2b. Decided by the Bugfixing session. Review: LAND by reading. NOT RUN yet: the rented machine lacks the packs of land/nb1233. To run: test_hand_receipts, test_hand_receipts_baked (after the bake), test_specs_apply, test_place_by_hand, hand_lines_fresh_smoke.

## Independent review 2026-12-24 · fe89a73e2b63 · fresh reviewer FIX.1326

- reviewer: fresh reviewer FIX.1326
- day: 2026-12-24
- sha: fe89a73e2b63
- verdict: land
- check: test_hand_receipts.py
- source: <storage>/topics/bugfixing-1223/review-1326.md
- recorded_by: 8b106d6d-3a5f-5385-ba46-db3b17e390f5

## Tests 2026-12-24

Rented machine, fe89a73e2b: 138 Python tests OK (test_hand_receipts, test_specs_apply, test_place_by_hand and five more; results fix-1326-hand-road-style-1224-1224-154810-3806693). place_by_hand.py check of the fort's spec names 4 exits that do not meet (5579, 5567, 5598, 5599); not touched by this ticket. Joins the next bake's joint branch; after that bake: test_hand_receipts_baked.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
