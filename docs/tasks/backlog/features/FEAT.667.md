---
id: "FEAT.667"
kind: "feature"
status: "done"
priority: "P1"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {"visual": "Global reader spans viewport height with sane top/bottom margins and auto-loads default entry on open"}
topic_plan: "self"
fast_check: "Focused GDScript HUD/news reader smoke test"
deep_check: "quick_gate.sh + visual check"
landed: "09cdf2d2c954 2026-12-19"
implementers: ["agy-ca702afd"]
review: {"reviewer": "fresh reviewer f41356e4 (Antigravity subagent)", "day": "2026-12-18", "sha": "09cdf2d2c9", "verdict": "land", "check": ["wave4_dialogs_smoke"], "source": "reviewer's own transcript, Antigravity session f41356e4 (verdict PASS at 09cdf2d2c9)", "landed": "09cdf2d2c954 2026-12-19", "topic": {}, "recorded_by": "de1f7735-7aa1-43a8-b8e6-bbcdf0609d17"}
requests: ["5ed7e355e9b587c0220cab2af31089e7"]
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# FEAT.667 — Global reader full vertical height with margins and auto-load default option
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- Global reader window spans full viewport vertical height minus sane top and bottom margins.
- Opening the global reader automatically loads the default option (recent/unread news, help entry, etc.).

Capture rooms: 117088

## Validation

- `tests/news_reader_smoke.gd` (or dedicated global reader smoke test)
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
- Request `5ed7e355e9b587c0220cab2af31089e7` (2026-12-18T21:38:20.756Z, install `2d367134`), rooms: Old East Road (117088)
  > GLobal reader shall take full screens vertical space, except for some sane margin up and down. It should also load the default option automatically - recent news, or unread news or help file entry etc etc

## Request picture

- `<keep>/finds/request-pictures/5ed7e355e9b587c0220cab2af31089e7.webp` (Old East Road (117088))

## Independent review 2026-12-18 · 09cdf2d2c9 · fresh reviewer f41356e4 (Antigravity subagent)

- reviewer: fresh reviewer f41356e4 (Antigravity subagent)
- day: 2026-12-18
- sha: 09cdf2d2c9
- verdict: land
- check: wave4_dialogs_smoke
- source: reviewer's own transcript, Antigravity session f41356e4 (verdict PASS at 09cdf2d2c9)
- recorded_by: de1f7735-7aa1-43a8-b8e6-bbcdf0609d17

## Note 2026-12-22

Reopened 2026-12-22: request camera in request 5ed7e355e9b587c0220cab2af31089e7 (<keep>/finds/remote/records), room 117088, camera pose 3474.62:17.9:1231.33:0.7:28.4, field of view 40. Picture missing: no passed picture of the whole room from this camera on or after the landing 09cdf2d2c954 2026-12-19. The review of 2026-12-22 and its named check stand.

## Request link 2026-12-22

the request's words, room and day are this ticket's own; the intake held it for this ticket (requests 5ed7e355e9b587c0220cab2af31089e7)

## Retake 2026-12-24

The verifier could not answer from the pictures (tools/verify_tickets.py apply): No global reader is visible in 117088-player or 117088-overview: both show only the building exterior/town from outside with no reader panel, and the request picture shows only the night cobblestone street with no reader. The full-viewport-height reader, its top/bottom margins and the auto-loaded default entry are not shown.
Missing view: room 117088, player eye height, with the global reader panel open on screen: full viewport height, sane top and bottom margins, default entry loaded on open
Capture plan: cb78a9c9fc6a9e4b83ea267e2ed993ab4556d37e7fc7add43f01338c3418b069

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
