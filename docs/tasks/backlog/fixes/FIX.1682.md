---
id: "FIX.1682"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "House kit"
requests: ["4329683b6fabf8210fca4ba1e028da4f"]
track: "House kit"
verification: {"visual": "11794 east: the hut's door is lower than its wall and in scale"}
topic_plan: "self"
fast_check: "python3 -m unittest tests.test_door_height"
deep_check: "shots of 11794 after the bake"
implementers: ["1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a", "House kit"]
stage: "in-progress"
branch: "fix/fornost-home-911-1225"
worktree: "mume3d-way-station-229"
assignment: {"session": "1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a", "name": "House kit", "machine": "archalpha", "worktree": "mume3d-way-station-229", "branch": "fix/fornost-home-911-1225", "started": "2026-12-25T00:37:35Z"}
---

# FIX.1682 — 11794 Brushy Grassland: the hut's door is far too big for the hut
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

Capture rooms: 11794, 11793, 11792
- The hut's door is never taller than the wall it stands in and is scaled with its model.
- The huts and gems that change by the rule are listed in this ticket.
- The hidden way of 11473 east stays unmarked.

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

## Request picture

- request 4329683b6fabf8210fca4ba1e028da4f, 2026-12-24T23:35:51Z, room 11794 Brushy Grassland
- the user: "The door is too big for the hut"
- picture: `<keep>/finds/request-pictures/4329683b6fabf8210fca4ba1e028da4f.webp` (a full-height arched door, taller than the whole hut it stands on)

## House kit 2026-12-25

Assigned to House kit. In work on fix/fornost-home-911-1225.
