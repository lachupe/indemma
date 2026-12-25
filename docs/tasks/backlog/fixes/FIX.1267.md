---
id: "FIX.1267"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "Effects cast on the player trigger lower-right effect notifications"}
topic_plan: "self"
fast_check: "Focused GDScript lower-right HUD effect notice smoke test"
deep_check: "quick_gate.sh"
landed: "fe4a66cf8337 2026-12-19"
implementers: ["agy-ca702afd"]
review: {"reviewer": "fresh reviewer afd5ee2e (Antigravity subagent)", "day": "2026-12-18", "sha": "fe4a66cf83", "verdict": "land", "check": ["hud_lower_right_smoke"], "source": "reviewer's own transcript, Antigravity session afd5ee2e (verdict PASS at fe4a66cf83)", "landed": "fe4a66cf8337 2026-12-19", "topic": {}, "recorded_by": "de1f7735-7aa1-43a8-b8e6-bbcdf0609d17"}
requests: ["b4f37c372eb13f813dcfa2ed43b9ef63"]
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# FIX.1267 — Lower-right effect notifications do not recognize effects cast on player
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- Effects cast on the player are recognized and trigger lower-right effect notifications.

## Validation

- `tests/hud_lower_right_smoke.gd`
- `tools/quick_gate.sh --landing`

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

## Player request
- Request `b4f37c372eb13f813dcfa2ed43b9ef63` (2026-12-18T21:43:13.703Z, install `2d367134`), rooms: Lodging Foyer (117080)
  > I think right lower notification did not recognize the effectys casted one me

## Request picture

- `<keep>/finds/request-pictures/b4f37c372eb13f813dcfa2ed43b9ef63.webp` (Lodging Foyer (117080))

## Independent review 2026-12-18 · fe4a66cf83 · fresh reviewer afd5ee2e (Antigravity subagent)

- reviewer: fresh reviewer afd5ee2e (Antigravity subagent)
- day: 2026-12-18
- sha: fe4a66cf83
- verdict: land
- check: hud_lower_right_smoke
- source: reviewer's own transcript, Antigravity session afd5ee2e (verdict PASS at fe4a66cf83)
- recorded_by: de1f7735-7aa1-43a8-b8e6-bbcdf0609d17

## Note 2026-12-22

Reopened 2026-12-22: request camera in request b4f37c372eb13f813dcfa2ed43b9ef63 (<keep>/finds/remote/records), room 117080, camera pose 3486.24:17.32:1194.52:4.3:35.2, field of view 40. Picture missing: no passed picture of the whole room from this camera on or after the landing fe4a66cf8337 2026-12-19. The review of 2026-12-22 and its named check stand.

## Request link 2026-12-22

the request's words, room and day are this ticket's own; the intake held it for this ticket (requests b4f37c372eb13f813dcfa2ed43b9ef63)

## Retake 2026-12-24

The verifier could not answer from the pictures (tools/verify_tickets.py apply): stills cannot show this: no picture shows the lower-right effect-notification area or an effect being cast on the player; 117080-player and 117080-overview only show the room and contain no UI overlay
Missing view: room 117080, the lower-right effect-notification overlay while an effect is cast on the player, at eye height/play time
Capture plan: 9059f62a03d1f4191f728f3c2f2c5ef41a934c4ac1e2c42bea44d95434ed78bf

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
