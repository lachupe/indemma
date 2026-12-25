---
id: "FIX.1537"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
requests: ["229bb89084b6efee1cd65b11607e4f56"]
verification: {"scenario": "A house, hut or tower icon that is seen through shows no porch glow, and shows it again when solid"}
topic_plan: "self"
fast_check: "tests/portal_icons_smoke.gd"
deep_check: "none: the rule test covers every icon kind with a porch lantern"
landed: "fbea63fa065c 2026-12-23"
landed_work: "6f62fa46b17e"
review: {"reviewer": "indemma-reviewer (fresh agent)", "model": "opus", "day": "2026-12-23", "sha": "fbea63fa065c", "verdict": "land", "check": ["portal_icons_smoke"], "source": "subagent report 2026-12-23, session Fix 1537 and 1131 white ball, drips", "topic": {}, "recorded_by": "4e7c202e-c3e2-4c76-894c-5ab01f42c2c0", "landed": "fbea63fa065c 2026-12-23"}
implementers: ["4e7c202e-c3e2-4c76-894c-5ab01f42c2c0", "FIX.1537, 1131: white ball on the jetty, drips outdoors", "Fix 1537 and 1131 white ball, drips"]
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# FIX.1537 — A plain white ball hangs beside the player on Windblown Jetty (1732)
## Goal and scope

Request: the user in play, 2026-12-22: "what is this ball?#"
Outcome: no unexplained white ball stands or floats on the jetty.
Depends on: not analysed yet
Constraints: not analysed yet

Fact and owner: not analysed yet

## Acceptance

- no unexplained white ball stands or floats on the jetty.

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

The user in play, 2026-12-22, version 0.3.0, at Windblown Jetty (1732), verbatim: "what is this ball?#"

| Request | Room | Words | Picture |
| --- | --- | --- | --- |
| 229bb89084b6efee1cd65b11607e4f56 | 1732 | what is this ball?# | <keep>/finds/request-pictures/229bb89084b6efee1cd65b11607e4f56.webp |

Capture rooms: 1732

Done when: no unexplained white ball stands or floats on the jetty.

## Note 2026-12-23

2026-12-23 cause: the ball is the porch lantern's glow (PropLights LampGlow, a sphere of 8 sides) of the Grey Havens Lighthouse (1733), whose front is 1732's south side. PortalIcon.set_faded() makes the tower see-through for the camera, but the glow was no piece of the icon and stayed solid. The house kit's lanterns had the same fault, mended after 0.3.0 by 5e5f39ebe8. Fix on fix/1537-white-ball-1223: the icon hides its glows while faded. No bake.

## Independent review 2026-12-23 · fbea63fa065c · indemma-reviewer (fresh agent)

- reviewer: indemma-reviewer (fresh agent)
- model: opus
- day: 2026-12-23
- sha: fbea63fa065c
- verdict: land
- check: portal_icons_smoke
- source: subagent report 2026-12-23, session Fix 1537 and 1131 white ball, drips
- recorded_by: 4e7c202e-c3e2-4c76-894c-5ab01f42c2c0

## Note 2026-12-23

2026-12-23 proof on the real map: at 1732 the icon of space:lighthouse (tower, Elven_Lighthouse.glb) holds a LampGlow 2.8 above the floor, 7.65 south of the room's centre, radius 0.11; with the fix it is hidden while the tower is faded. portal_icons_smoke fails for house, hut, tower and the Prancing Pony model without the fix, passes with it (78 checks). 189 building icons meet the rule for a porch glow. Not checked by picture.

## Retake 2026-12-24

The verifier could not answer from the pictures (tools/verify_tickets.py apply): no picture shows the place in the light that makes the ball: the ball was the lighthouse porch lantern's glow (night_only in PropLights.attach_porch), and both pictures are in daylight, where that glow is never drawn, faded or not; the request was at night
Missing view: room 1732 at night, the request camera 229bb890 (looking north along the jetty, the lighthouse behind the camera and faded)
Capture plan: 1d9ab7dd889201439a85c08b78c819da885fff7596525e621ecaeaf4033f90e6

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
