---
id: "FIX.1276"
kind: "fix"
status: "needs-verification"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"visual": "Down exit at On the Shore of a Lake (606) does not tear surrounding terrain"}
topic_plan: "self"
fast_check: "Focused terrain/down-exit continuity rule test"
deep_check: "quick_gate.sh + bake + visual check"
implementers: ["agy-ca702afd"]
landed: "8aef7e3ef02f 2026-12-19"
stage: "shots"
branch: "fix/1276-down-exit-terrain-tear-1219@8aef7e3ef02f8b717aa24f6956398f55326f0535"
stage_note: "Verifier \u00b7 visual \u00b7 Down exit at On the Shore of a Lake (606) does not tear surrounding terrain \u00b7 capture --queue"
requests: ["7dd80c4008089f029b1670287a8704ee"]
---

# FIX.1276 — Down exit tears terrain at On the Shore of a Lake (606)
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- Down exit at On the Shore of a Lake (606) does not tear the surrounding terrain or cut a black pit under the water.

Capture rooms: 606

## Validation

- Focused terrain/down-exit continuity rule test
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
- Request `7dd80c4008089f029b1670287a8704ee` (2026-12-18T22:50:05.066Z, install `10947ad3`), rooms: On the Shore of a Lake (606)
  > exit down is tearing the terrain. For one, this is a bug. For other, room below should likely be an instance

## Request picture

- `<keep>/finds/request-pictures/7dd80c4008089f029b1670287a8704ee.webp` (On the Shore of a Lake (606))

## Pictures read 2026-12-22

A fresh verifier read the pictures of 2026-12-19 (<storage>/ticket-shots/stabilize-nobake-1219/laptop and its two retake folders; full text in <storage>/topics/stabilize-1221/VERDICTS-1222.md). Reading: retake: the torn ground wall and the pit stand in the picture of 2026-12-19, but main changed the room below since (01bdd0946b). View wanted: 606:orbit:30:0.65:26. Not applied as a verdict: tools/verify_tickets.py takes only its own capture as evidence, and these were custom views, so stage and status stay. Retake ordered 2026-12-22 (board 51ff0b5d986d).

## Request link 2026-12-22

the torn-terrain half of the request is this ticket; the instance half was filed as MAPEDIT.1474 (requests 7dd80c4008089f029b1670287a8704ee)
