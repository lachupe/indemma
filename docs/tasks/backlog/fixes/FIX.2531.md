---
id: "FIX.2531"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "21957 has one ladder and the banks at 21965 and 21966 show no plank-like face"}
topic_plan: "self"
fast_check: "test_lorien_rooms"
deep_check: "the pictures at 21957, 21965 and 21966 after the bake"
implementers: ["5c235dbf-c890-43d7-a356-d05fe72d88a6", "bugs-lorien"]
---

# FIX.2531 — A loose ladder stands beside a ladder exit at 21957, wooden planks lie on the Lorien rampart and stream banks
## Goal and scope

Request: "A loose ladder stands beside a ladder exit at 21957, wooden planks lie on the Lorien rampart and stream banks" (map edit session, from pictures of 2027-01-01)
Outcome: one ladder at the way up of 21957, and banks at 21965 and 21966 that read as earth and grass, not as boards
Depends on: none
Constraints: a room's words decide the look

Fact and owner: props of a room (the hand layer's `suppress`); the bank faces belong to `bake/side_pieces`

## Acceptance

- Room 21957 shows one ladder, the one that is climbed to the flet.
- No face that reads as a plank lies on the stream banks or the rampart at 21965 and 21966.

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

## Found by the map edit session, 2027-01-02

Seen in pictures of 2027-01-01: storage/tmp/after-bake-0101/more/lorien-21966.png and lorien-21965.png (brown planks at the bank).

## Cause and state, 2027-01-02

Two causes. The ladder: 21957 drew the prop ladder of its words beside the ladder of its way up; commit b00b4bbf0e (in today's bake) suppresses the prop, and test_lorien_rooms test_a_ladder_that_is_the_way_up_stands_only_once guards it. The planks: no prop at all, they are the upright brown cut faces of the stepped stream banks, the same fault as at 21959 and 21966, now FIX.2537 (bake/side_pieces). Left: one picture of 21957 after today's bake, and FIX.2537.

## Pictures on the new world, 2027-01-02

Main c625f2ff3c, eye level in four directions and one orbit each. 21957: one ladder, the climbed one against the rampart on the south side; the prop ladder is gone. 21967: the path's edging runs from the bridge to the fountain's ring. The bank faces at 21965 and 21966 are NOT judged here: they wait for FIX.2537 and the next bake. Pictures: storage/topics/bugfix-0102/lorien/newworld/ (ladder-sheet.png, path-sheet.png).
