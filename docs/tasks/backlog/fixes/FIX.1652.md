---
id: "FIX.1652"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
worker_size: "small"
---

# FIX.1652 — 3852 Small Pond under the Cliff (Fornost) draws no pond: its floor is dry paving with a puddle under the stream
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

## Request and finding 2026-12-24

Found while building FIX.1614 (the user, 24 Dec, of the sewer over this place: "you are allowed to fix such things, report though"); its own ticket by the coordinator of FIX.1614. The room, 3852 Small Pond under the Cliff: "This pond lies just below the base of the cliff. A small, decorative stream of water flows through a hole in the side of the cliff a dozen or so feet above the surface, and gently plunges down into the pond." Its contents: "A placid pond is here, inviting you to take a refreshing drink." Now: the room is CITY on the map, so its floor is town paving. No pond is drawn. The only water is the small pool of the wall fall that FIX.1614 adds under the stream (about 2.5 m wide). Cause: bake/room_rules/room_facts/water.py pool_shape() gives a pond floor only where the ground type is one of water or shallow; a CITY room is refused before its name is read, although the name matches POND_WORDS. Wanted: a small pond at the foot of the cliff, on the west side where the stream falls, with an irregular bank and paving or grass round it; a player still walks through from 3851, 3861 and the stable 119734, so it is a pond in a part of the room, not a room of water. Take the cause generally: list first which other rooms of a dry terrain are named a pond or a pool and would change with the rule. The stream, its hole and the climb beside it (FIX.1614) stay.

## Pictures

Capture rooms: 3852
