---
id: "FIX.1573"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "117087 looking north shows 117659 with a whole plank front and a grassy hill over and beside it"}
topic_plan: "self"
fast_check: "structure_dial_smoke"
deep_check: "picture check in the next capture round"
implementers: ["1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a", "House kit"]
landed: "b5c060398d0a 2026-12-24"
landed_work: "b5c060398d0a"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# FIX.1573 — Bree 117659, the hobbit home north of the park: its turf hill is plain green sheets that cut through the plank front (117087 north)
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- Seen from 117087 looking north, the front wall of 117659 is whole: no turf hangs before it from corner to corner.
- The door north of 117087 stands in that front wall.
- The house is believable in size: the top of its hill stays under the ridge of a pitched roof (8.35).
- The hill over and beside the house has the grass grain and colour of the ground before it.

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

## Cause

Untextured: MapRoof.build_hillside() drew the hill with a plain material (no picture, DETAIL_NONE) in colours of its own. Across the front: Smial.ridge() folded the front edge of the hill down to the ground and 1.65 out before the wall over the outer half of the front, on coarse columns, hence the jagged sheets. Cured in 14731572b2: the turf picture of the ground in the colour of the ground outside, a stone course along the wall head, the bank only beside the house. No bake. Not seen in the game yet.

## Closing review 2026-12-25

Held. Bullets 1 to 3 are shown (whole plank front, arched door in it, hill under the neighbour ridge). Missing: bullet 4, grass grain on the hill; the hill is grey-green and smooth, the ground before it yellow-olive. Cheapest proof: one low orbit from 117087 north, pitch about 0.5, hill and ground in one frame (117659 north). Review: storage/topics/feat-633/review-43/claude-1221/closing-review-1225.md

## Closing review 2026-12-25

Room 117659 north (Bree): the stone course along the head of the plank front is very thick, about a quarter of the wall height, and plain. Missing with bullet 4 above; the same low orbit from 117087 north shows it. Review: storage/topics/feat-633/review-43/claude-1221/closing-review-1225.md

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
