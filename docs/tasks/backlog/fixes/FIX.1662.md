---
id: "FIX.1662"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
worker_size: "small"
requests: ["FIX.1614"]
verification: {"scenario": "the door of a climb at a rock face stands upright at its head"}
topic_plan: "self"
fast_check: "vertical_entrance_smoke"
deep_check: "landing gate"
implementers: ["8b106d6d-3a5f-5385-ba46-db3b17e390f5", "Bug fix tickets"]
user_word: {"quote": "If the ticket is old, before the cave reshaping or during it - close.", "day": "2026-12-29", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-29"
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
- Every room on the map whose door moves is counted and named. (3852, where this was found, does not move by this rule: it is underground, its far room is indoor and its way is no way over the ground. It needs its own answer.)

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

## Parked 2026-12-24 (decided by the Bugfixing session)

First version: `fix/1662-door-at-the-climbs-head-1224` @ e84b9948ff65cb5a251ca7c56d989bbcb0ee48d3 (pushed, not to land). Review HOLD: storage/topics/bugfixing-1223/review-1662.md.
It moves the up door of five rooms (108250 2005 8505 6464 118657), none of them 3852. Why it does not go on:
- 6464's words put the block of branches before the climb, not on top. At 2005 the sill is about 0.37 m in the ground.
- The upper rooms already draw their own flat door for the same way, 8 to 14 m along: two doors for one way. One leaf per way must be decided first.
- The label hangs out over the drop; the leaf opens over the drop; facts row way.lid would become false.
- Three pictures (storage/rented/results/fix-1662-door-at-the-climbs-head-1224-1224-202102-2929636/pics, views foot:108250, head:108251, vale:118658): the label shows at the head at 108250, no clear leaf; no door is seen in the other two. They were taken from too far away to judge the leaf.
To take up again: settle one leaf per way, then 3852 itself, then views close to the climb's head.

## Closed as old 2026-12-29

Closed by the user's rule for faults reported before or during the cave reshaping (up to 26 Dec), not because a cure was proven. Not done: One leaf per way, then 3852.. A fault seen again becomes a new ticket.

## Closed by the user, 2026-12-29

> If the ticket is old, before the cave reshaping or during it - close.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
