---
id: "FIX.1313"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
worker_size: "medium"
---

# FIX.1313 — Room prints miss PortalIcon and way geometry drawn by a room's local space: tools/room_fingerprint.gd walks only the MapRoomView, so a rim or entrance change (FIX.1000 at 10037) prints unchanged and is sent back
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

## Evidence 2026-12-20

tools/room_fingerprint.gd --rooms builds a room as MapWindow.make_room() does (build_map_room, RoomMaterials, MapProps, BridgeAbutment, mark_rock) and walk()s only that MapRoomView. A local space's front icon (PortalIcon, built by LocalSpaceRoot.add_icon(), PortalIcon.build_shaft_rim/build_stair_head/CaveMouth/hatches) hangs under the window's LocalSpaceRoot, not under the room, so the print never sees it; tools/space_dump.gd --nodes walks LocalSpaceRoots but only for its discovery fixture. Measured on the test machine (2026-12-20, detached worktrees, <storage>/fix1000-unchanged/): room_fingerprint --rooms=10037 on a2508980ca (before the FIX.1000 merge) and 05ce5f4bd3 (after) gives byte-identical files. The same LocalSpaceRoots built with configure()+follow() as space_dump --nodes does differ for 7 of 62 spaces entered upward, among them space:upon-a-mossy-rock (front 10037 up): before Portal_shaft/Landing (3.4 m box at 4.4 m) + RockFace (1.8 x 4.4 x 0.98), after one RockFace rock mass 4.8 x 4.8 x 4.5. Also changed: rocky-ledge 111584, a-space-in-the-old-forest-road-2 107530, on-the-branches-of-the-tree 21382, top-of-a-webbed-tree 6109, upon-the-branches-of-fir-trees 110881. Fix direction: the print of a room also walks every LocalSpaceRoot whose Portal or main way starts in that room (layout.portals_from(room), front_way), and side doors held by the room, built as the window draws them; tools/room_prints.sh then catches entrance and rim changes. Until then a ticket whose change is a space's icon needs a picture verdict, not the print.
