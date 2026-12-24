---
id: "FIX.1662"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Bug fix tickets"
worker_size: "small"
requests: ["FIX.1614"]
verification: {"scenario": "the door of a climb at a rock face stands upright at its head"}
topic_plan: "self"
fast_check: "vertical_entrance_smoke"
deep_check: "landing gate"
implementers: ["8b106d6d-3a5f-5385-ba46-db3b17e390f5", "Bug fix tickets"]
stage: "in-progress"
branch: "fix/1662-door-at-the-climbs-head-1224"
worktree: "mume3d-bf-1662"
assignment: {"session": "8b106d6d-3a5f-5385-ba46-db3b17e390f5", "name": "Bug fix tickets", "machine": "archalpha", "worktree": "mume3d-bf-1662", "branch": "fix/1662-door-at-the-climbs-head-1224", "started": "2026-12-24T18:51:20Z"}
---

# FIX.1662 — A door in a way over the ground lies on the floor away from its rock face
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: where a climb over the ground ends at a rock face, the way's door stands upright in that face at the climb's head, not flat on the ground at its foot.
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- A made-up way over the ground with a door and a rock face at its head has its leaf upright at the head, in the face; its open state clears the way.
- A way over the ground with no face at its head keeps its hatch as it is.
- Every room on the map whose door moves is counted and named (3852 is one).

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

## Cause and wish

Found in the second look at FIX.1614 (read in code, not yet pictured). src/runtime/rooms/room_exits.gd build_vertical_door(): with an anchor ground_way the hatch takes WayShape.point(anchor), the foot of the climb, and lies flat there; at 3852 that is about 3 m out from the cliff. Wish: where the climb ends at a rock face the door stands upright in that face at the climb's head, beside the fall's hole. Check after the bake of FIX.1614 first; other ways over the ground with a door keep their look unless pictures say otherwise. Nothing may show before the door is found.
