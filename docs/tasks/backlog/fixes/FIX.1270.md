---
id: "FIX.1270"
kind: "fix"
status: "done"
priority: "P0"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"measurement": "Moving down from room 614 completes without severe frame-time hitch or animation struggle"}
topic_plan: "self"
fast_check: "Focused vertical-exit transition / animation perf smoke test"
deep_check: "quick_gate.sh"
landed: "f1bef829a7f0 2026-12-19"
implementers: ["agy-ca702afd"]
review: {"reviewer": "fresh reviewer 0316dbaf (Antigravity subagent)", "day": "2026-12-19", "sha": "f1bef829a7", "verdict": "land", "check": ["climb_way_animation_smoke"], "source": "reviewer's own transcript, Antigravity session 0316dbaf (verdict PASS); it judged the diff of f1bef829a7, compared line by line on 2026-12-22", "landed": "f1bef829a7f0 2026-12-19", "topic": {}, "recorded_by": "de1f7735-7aa1-43a8-b8e6-bbcdf0609d17"}
requests: ["ac3f7dd036dced66463ed08839c2b2c2"]
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# FIX.1270 — Severe animation stutter when moving down from Passage through the Trees (614)
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- Moving down from Passage through the Trees (614) does not cause severe animation/frame-time stutter.
- Root cause identified from logs/frames.jsonl and fixed at the source with a regression check.

## Validation

- `tests/vertical_exit_stutter_smoke.gd` (or focused transition smoke test)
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
- Request `ac3f7dd036dced66463ed08839c2b2c2` (2026-12-18T22:51:11.370Z, install `10947ad3`), rooms: Passage through the Trees (614)
  > for some reason, going down leads to BIG struggles in the animation. Feels like even powerful PC is struggling with something

## Independent review 2026-12-19 · f1bef829a7 · fresh reviewer 0316dbaf (Antigravity subagent)

- reviewer: fresh reviewer 0316dbaf (Antigravity subagent)
- day: 2026-12-19
- sha: f1bef829a7
- verdict: land
- check: climb_way_animation_smoke
- source: reviewer's own transcript, Antigravity session 0316dbaf (verdict PASS); it judged the diff of f1bef829a7, compared line by line on 2026-12-22
- recorded_by: de1f7735-7aa1-43a8-b8e6-bbcdf0609d17

## Note 2026-12-22

Reopened 2026-12-22: request camera in request ac3f7dd036dced66463ed08839c2b2c2 (<keep>/finds/remote/records), room 614, camera pose 171.19:47.88:388.3:6.6:33.9, field of view 40. Picture missing: no passed picture of the whole room from this camera on or after the landing f1bef829a7f0 2026-12-19. The review of 2026-12-22 and its named check stand.

## Request link 2026-12-22

the request's words, room and day are this ticket's own; the intake held it for this ticket (requests ac3f7dd036dced66463ed08839c2b2c2)

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
