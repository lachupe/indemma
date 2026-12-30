---
id: "FEAT.914"
kind: "feature"
status: "open"
priority: "P1"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "A majestic oak in the live room contents is drawn, marked as special and remembered with room, time and branch or no branch; when the line is gone the tree is gone and its last sighting stays; an ordinary tree is not marked"}
topic_plan: "self"
fast_check: "A new smoke: room contents with the majestic oak, with and without its branch, without the tree, and with an ordinary tree line"
deep_check: "Landing gate"
---

# FEAT.914 — Track the trees that come and go, first of all the majestic oak that gives mages the staff branch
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

## Request

The user, 2026-12-30, in chat, on reviewing pushed play data (a player had sent the tree lines "A graceful and slender tree grows here." and "A sprawling, twisted tree grows here."): > Keys are objets, trees are also kinda dynamic, sometimes. Add a ticket to track trees. There is a special kind - majestic, which is very important. It provides mages with the branch for a staff ### Outcome - Trees listed among a room's objects are treated as things that can come and go, not as fixed scenery only. - The majestic oak is its own kind: easy to notice in the room, and its sightings are remembered (room, time, whether the branch was on it). ### Facts found (read 2026-12-30, main 67464d597f) - The line is "A tall and majestic oak tree grows here, surveying the lands about it." With the branch, the next line is "On the tree, there is a perfect oak branch." - data/map holds that line in three rooms: Mixed Forest (mume:14440059), At a Vantage Point (mume:5698599, with the branch) and Lush Fields (mume:10524508, with the branch). That is what the mapper saw once, not proof the tree stands there now. - data/items/faine/miscinfo.txt line 374: the oaks load at a few places (2 near NOC, 1 in the circle of stones in the NOC area, 1 in Eregion near Tall Orc, 1 in Dunland near the foresters, 1 in ABR, 1 in Emyn; it says 6 but lists 7), only 2 are up at one time, and a branch decays a few real hours after it is taken. Line 170: the carpenter in the Blue Mountains carves the staff from the branch. Old notes, not checked against the game. - data/items/room_objects.json files the majestic oak as a plain fixture tree. Other trees stand there under stationary_mobs (for example "A sprawling, twisted tree grows here."), so tree lines are of two sorts already. src/runtime/session/fixed_objects.gd treats a tree as fixed, with nothing to do but Examine. - data/items/items.json has "a perfect oak branch" (from mumedb). ### Open points for refinement - Does the bake draw the three mapped oaks permanently? If so the tree shows when it is not there. Changing that needs a bake; tracking and marking in the client may not. - Which other tree lines come and go, and which always stand. - How sightings are shown (map mark, list, message), and whether players share them: a shared sighting tells everyone where a contested tree is, so ask the user.
