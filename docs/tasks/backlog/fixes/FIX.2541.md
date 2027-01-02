---
id: "FIX.2541"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
---

# FIX.2541 — A sign on an indoor wall is drawn as a street sign on a post by the door, and a second time as a notice board (3914 and about 14 more rooms)
## Goal and scope

Request: FIX.2533, fault list of 2027-01-02: "3914/3915: signpost, log and notice board inside the bath house".
Outcome: a sign that the words put on an indoor wall hangs on a wall, once.
Fact and owner: the kind and place of a prop: data/props/rules.json and bake/props

## Acceptance

- In 3914 one brass sign hangs on a wall; no post and no notice board stands on the floor.
- Shop signs in streets keep their post by the door.
- A sign that the words hang up or fix to a wall in an interior hangs on a wall.

## Validation

<Use tools/task_index.py route to link topic acceptance, a fast regression test and deeper coverage or its rationale.
Name the actual checks for this ticket and any required visual or live follow-up.
For test-only proof list exact Python test filenames or smoke names here. Keep unrelated checks outside this section.>

## Decisions and evidence

Cause: the reading files the sign as `sign_trade`, whose rule is a board on a post at the way in ("approach"), indoors or not, although the reading says place "walls". data/items/room_objects.json files the same line as a sign again, data/props/contents_kinds.json maps that to `notice`, and bake/props/contents.py only skips a kind the room already has, so it adds a notice board. About 14 interior rooms with such a reading share it (mume:12586685, 11396600, 12314609, 12739953, 10306875, 14772997, 1535923, 5722952, 6921107, 7693954 and others).

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>
