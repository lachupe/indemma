---
id: "FIX.1682"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
requests: ["4329683b6fabf8210fca4ba1e028da4f"]
topic_plan: "self"
verification: {"visual": "11473 west: the hut stands with its own door in scale; unfound a closed wall"}
fast_check: "python3 -m unittest tests.test_gem_part_leaves"
deep_check: "tests/gem_leaves_smoke.gd; shots of 11473 west after the bake"
implementers: ["1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a", "House kit"]
track: "House kit track"
user_word: {"quote": "IF house kit already adjusted some place and landed. And there is a ticket about this place - close it.", "day": "2026-12-30", "source": "the user to the Bugfixing session, about 22:00, relayed on the board (a8d646a8baa0)", "recorded_by": "6f05406a-8f1e-50de-9ca7-a08a71901553"}
closed: "2026-12-30"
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

## Where the big door comes from, 2026-12-25 (House kit; not cured)

Found by reading the edge table (data/world/edges.json.gz), not by a picture: the hut is gem.swanfleet-cabin (houses_small_cabin at part scale 0.6: 3.3 m high, its own plank door 1.36 x 2.26 m). The big arched door is not the hut's: edge 11792:west|11794:east carries the mannish gate arch opening 2.75 x 3.4 m (the gem blanks the doorway piece, bake/sockets/gem_fronts.py, but keeps the opening), and the door 11473:west (the cottage's hidden way, secret true) hangs the mannish kit leaf (WallKits.leaf_of()) in that same 2.75 x 3.4 arch; nothing scales either to the gem's model. So a leaf 3.4 m high stands against a hut 3.3 m high. Rule still to build, in the game or the bake where a gem-owned way's leaf is sized: a leaf is never higher than the gem's wall (3.3 m here) and scales with the model, and a hidden way's leaf shows nothing before it is found (the picture shows a leaf at a way marked secret: check that too). Needs a Godot run to confirm which node draws it; no code changed. Other gems with part scale below 1 and a way door: to list once the rule has a place.

## House kit check 2026-12-30

Fix 16d150221f is on main. The door opening at 11794 east is now 2.0 x 2.7 m beside a hut 3.3 m high; it was 2.75 x 3.4 m. Read from the baked data, no new picture.

## Closed by the user, 2026-12-30

> IF house kit already adjusted some place and landed. And there is a ticket about this place - close it.

Source: the user to the Bugfixing session, about 22:00, relayed on the board (a8d646a8baa0). Recorded by 6f05406a-8f1e-50de-9ca7-a08a71901553.
