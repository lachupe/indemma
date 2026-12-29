---
id: "FIX.1679"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "House kit"
verification: {"visual": "At 34459 south and 34457 north the shut rock covers the whole archway; opened the archway shows; unseen a plain wall"}
topic_plan: "self"
fast_check: "test_doorway_openings"
deep_check: "after-bake pictures of 34459 south and 34457 north"
implementers: ["1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a", "House kit"]
stage: "in-progress"
branch: "feat/rivendell-homes-1444-1223"
worktree: "mume3d-homes-1444"
assignment: {"session": "1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a", "name": "House kit", "machine": "archalpha", "worktree": "mume3d-homes-1444", "branch": "feat/rivendell-homes-1444-1223", "started": "2026-12-24T23:40:13Z"}
track: "House kit track"
---

# FIX.1679 — A hidden way's rock covers the whole archway while it is shut, carved frame included
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- Seen but shut, at 34459 south and 34457 north, rock covers the opening and the carved frame edge to edge, and no rock is stretched out of shape.
- Opened, the carved archway shows. Unseen, the side is a plain whole wall.
- Rock doors that are not hidden look as before.

Capture rooms: 34459 south, 34457 north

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

## Request and plan, 25 December 2026

The user, shown 34459 south (a narrow upright boulder in a carved frame, the hidden way to Durin's Way 34444): "May be this rock has to cover the whole archway". Wanted: seen but shut, a wide rock (or two or three overlapping, none stretched) covers opening and carved frame edge to edge; opened, the archway shows; unseen, a plain whole wall (FIX.1676 does that). Finding: the rock is sized to the opening (1.5 x 3.05 for wallkits/dwarven/gate) and the frame, about 2.8 wide, stands in no row. Plan: tools/doorway_openings.py also measures the frame into data/doorway_openings.json, bake/edges/kit_face.py hands it on with the opening, way_looks.gd hang_boulder_leaf() uses it. Needs a bake. Reach by light Python: 133 boulder, 51 heap and 3 inlay hidden ways in a kit gate; 27 rock doors that are not hidden stay as they are. Capture rooms: 34459 south, 34457 north.
