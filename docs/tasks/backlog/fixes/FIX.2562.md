---
id: "FIX.2562"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
---

# FIX.2562 — Caras Galadhon: a grey block hides the view in the Shadow of a Bridge (22531), most likely the pier of the bridge of 21966
## Goal and scope

Request: found in the pictures of 2027-01-02 (FIX.2533); first filed as part of FIX.2536, which cured another fault
Outcome: who stands in 22531 sees the underside or the pier of the bridge as white stone, not a plain grey block over the view
Depends on: none

Evidence, 2027-01-02:
- The words: 22531 is named "In the Shadow of a Bridge".
- The scene dump there finds `MapRoom_21966/Props/bridge` (BridgeModel) at x 6384, y -1.23, straight over the room.
- Two pictures from the same camera, before and after the trunk fix (FIX.2536), show the same block: it is no trunk.
- Pictures on the test machine: storage/topics/bugfix-0102/lorien/shots/two/block.png and block-noland.png.

Not proven: the block was not hidden by itself, so "pier of that bridge" is by its place only. First step: hide
`Props/bridge` of 21966 and take the same picture.

## Acceptance

- From the camera of block.png no plain grey block covers the view; what stands there reads as the white stone bridge.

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
