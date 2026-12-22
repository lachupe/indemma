---
id: "FIX.1271"
kind: "fix"
status: "needs-verification"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"visual": "Mob and prop shadows at East Gate of Bree (120219) render cleanly without stippled diagonal artifacts"}
topic_plan: "self"
fast_check: "Focused shadow/shader material test"
deep_check: "quick_gate.sh + visual check"
landed: "1f02f842c234 2026-12-19"
implementers: ["agy-ca702afd"]
review: {"reviewer": "fresh reviewer d1ee9da6 (Antigravity subagent)", "day": "2026-12-18", "sha": "1f02f842c2", "verdict": "land", "check": ["lighting_smoke"], "source": "reviewer's own transcript, Antigravity session d1ee9da6 (verdict PASS at 1f02f842c2)", "landed": "1f02f842c234 2026-12-19", "topic": {}, "recorded_by": "de1f7735-7aa1-43a8-b8e6-bbcdf0609d17"}
requests: ["b4cbf15e11c68b5846249a9bccc636b4"]
stage: "shots"
stage_note: "waits for the picture from its request's camera, table picture-orders-1222.md"
---

# FIX.1271 — Mob and prop shadows render with strange stippled/dithered artifacts
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- Mob and prop shadows render smoothly without stippled/dithered diagonal artifacts.

Capture rooms: 120219

## Validation

- Focused shadow/shader contract test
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
- Request `b4cbf15e11c68b5846249a9bccc636b4` (2026-12-18T21:49:27.464Z, install `2d367134`), rooms: East Gate of Bree (120219)
  > shadows of the mobs are very strange

## Request picture

- `<keep>/finds/request-pictures/b4cbf15e11c68b5846249a9bccc636b4.webp` (East Gate of Bree (120219))

## Pictures read 2026-12-22

A fresh verifier read the pictures of 2026-12-19 (<storage>/ticket-shots/stabilize-nobake-1219/laptop and its two retake folders; full text in <storage>/topics/stabilize-1221/VERDICTS-1222.md). Reading: pass: yes: the shadows of the guards, the gatekeeper, the player and the lamp post are solid, no dots or hatching (fix1271_120219_shadows). Not applied as a verdict: tools/verify_tickets.py takes only its own capture as evidence, and these were custom views, so stage and status stay.

## Independent review 2026-12-18 · 1f02f842c2 · fresh reviewer d1ee9da6 (Antigravity subagent)

- reviewer: fresh reviewer d1ee9da6 (Antigravity subagent)
- day: 2026-12-18
- sha: 1f02f842c2
- verdict: land
- check: lighting_smoke
- source: reviewer's own transcript, Antigravity session d1ee9da6 (verdict PASS at 1f02f842c2)
- recorded_by: de1f7735-7aa1-43a8-b8e6-bbcdf0609d17

## Note 2026-12-22

Reopened 2026-12-22: request camera in request b4cbf15e11c68b5846249a9bccc636b4 (<keep>/finds/remote/records), room 120219, camera pose 3532.31:16.69:1284.39:1.9:38.1, field of view 40. Picture missing: no passed picture of the whole room from this camera on or after the landing 1f02f842c234 2026-12-19. The review of 2026-12-22 and its named check stand.

## Request link 2026-12-22

the request's words, room and day are this ticket's own; the intake held it for this ticket (requests b4cbf15e11c68b5846249a9bccc636b4)
