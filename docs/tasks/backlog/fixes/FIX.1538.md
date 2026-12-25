---
id: "FIX.1538"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
requests: ["8aa8578ebc64da950c73547ec7ddc2be"]
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# FIX.1538 — Harry's Manor: the foot of the front wall flickers as the camera moves (117691)
## Goal and scope

Request: the user in play, 2026-12-22: "The place where the wall contacts the ground (front wall) flickers when i move the camera around"
Outcome: the wall foot stays steady while the camera moves.
Depends on: not analysed yet
Constraints: not analysed yet

Fact and owner: not analysed yet

## Acceptance

- the wall foot stays steady while the camera moves.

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

The user in play, 2026-12-22, version 0.3.0, at Harry's Manor (117691), verbatim: "The place where the wall contacts the ground (front wall) flickers when i move the camera around"

| Request | Room | Words | Picture |
| --- | --- | --- | --- |
| 8aa8578ebc64da950c73547ec7ddc2be | 117691 | The place where the wall contacts the ground (front wall) flickers when i move the camera around | <keep>/finds/request-pictures/8aa8578ebc64da950c73547ec7ddc2be.webp |

Capture rooms: 117691

Done when: the wall foot stays steady while the camera moves.

## Note 2026-12-24

Already fixed: 3b876e5973 and ff13971c6c (2026-12-22, merge 37f41803ae), in v0.3.1 and main, not in v0.3.0 which the user played. Cause, by reading: the stone foundation's top lay at exactly the floor's height in a 0.5 m strip along the wall; it is now 0.04 m under the floor. Checked on the commits by Graphics 2026-12-24; not yet confirmed in play. Study: storage/topics/manor-foot-1538/cause.md.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
