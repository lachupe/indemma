---
id: "FIX.1715"
kind: "fix"
status: "done"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
user_word: {"quote": "If the ticket is old, before the cave reshaping or during it - close.", "day": "2026-12-29", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-29"
---

# FIX.1715 — A tent's door is only painted on: Large_Tent at 14432 has no opening behind its flap, so the way in from 14428 is walled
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

## Finding 2026-12-25

Measured for FIX.935 on main 56b35d0fab: the way 14428:north|14432:south meets the wall of the model Large_Tent. Its door in data/model_doors.json is a niche 0.08 deep, not an opening. Owner: bake/room_rules/model_doors.py: a model whose door is a niche is not one a way can enter; choose another tent, or draw the way's own door in front of it. Check how many other models in the table are niches and stand on a way in. Findings: <storage>/topics/bugfixing-1224b/935-findings.md

## Bugfixing 12-25: the first cause was wrong

Not a niche: depth 0.08 in data/model_doors.json is the door leaf's thickness; behind the leaf Large_Tent has a dark reveal 0.67 model units deep, like eight other houses measured. Cause: src/runtime/rooms/smial_model.gd:71 named_fit shrinks the 11.2 long tent into the 8 m room of 14432 (scale 0.714), so its door is 0.73 wide and 1.44 tall in a way window of 2.75 x 3.4; the rays hit the canvas above and beside it. At full size the door (1.02 x 1.97) is still under the mannish minimum 1.2 x 2.2 of data/folk_sizes.json. Eight rooms have the tent, five with a door in their way (13787 14432 18794 18795 113201), only 14432 measured as failing. Estimated in the same class in 8 m rooms: Barn, Farmhouse, Dunland_Round, Elven_Cottage (door top under 1.8). Recommended, not decided: cut the tent's flap to about 3.1 x 1.7 model units in tools/house_models.py (drawn about 2.2 x 1.2); a model change with a store push. Against: a tent longer than its room, or kit walls in place of tents, barns and farmhouses. Findings: storage/topics/bugfixing-1224b/1715-findings.md

## Closed as old 2026-12-29

Closed by the user's rule for faults reported before or during the cave reshaping (up to 26 Dec), not because a cure was proven. Not done: Cut a bigger flap or other choice; not decided.. A fault seen again becomes a new ticket.

## Closed by the user, 2026-12-29

> If the ticket is old, before the cave reshaping or during it - close.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
