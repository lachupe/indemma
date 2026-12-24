---
id: "FIX.1276"
kind: "fix"
status: "done"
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
requests: ["7dd80c4008089f029b1670287a8704ee"]
visual_proof: {"landed": "8aef7e3ef02f 2026-12-19", "scope": "d2cdea780bfdb6f0a63e5b100dc54f36b61466626d28fb7ade16e47d32edc374", "cameras": ["606|153.3:38.01:386.25:30.9:37"], "pictures": ["<keep>/finds/after-pictures/FIX.1276/2bb1cd7a6f6c48e56fcf8853df83a18a690097840f09e1b512e9d3ee7cefa6db-2026-12-24-606-player.png", "<keep>/finds/after-pictures/FIX.1276/9870a5036bcdeaf7ddb8a14a13d1df54c38417525419a134d2d1ff384ad37e06-2026-12-24-606-down.png", "<keep>/finds/after-pictures/FIX.1276/0d28033ac1f3828628742b5015f5816dbe109fbf1274389576198b9f6edb72e7-2026-12-24-606-overview.png"], "condition": "Down exit at On the Shore of a Lake (606) does not tear surrounding terrain", "head": "8cbc59f499b7aeb78846c4bc0c247c001f502750", "reason": "yes: the down exit in 606-player.png and 606-down.png has a clean rectangular rim and dark hole with the surrounding dirt and grass intact, no torn terrain around it"}
user_word: {"quote": "Close the tickets that passed verification.", "day": "2026-12-24", "source": "the user to the verification session, after its report of the tickets that passed the screenshot check", "recorded_by": "98eadd96-ad25-5797-8023-ee0843e66119"}
closed: "2026-12-24"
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

## Verification 2026-12-24: passed

The pictures the verifier passed it on (kept, FIX.791):
- <keep>/finds/after-pictures/FIX.1276/2bb1cd7a6f6c48e56fcf8853df83a18a690097840f09e1b512e9d3ee7cefa6db-2026-12-24-606-player.png
- <keep>/finds/after-pictures/FIX.1276/9870a5036bcdeaf7ddb8a14a13d1df54c38417525419a134d2d1ff384ad37e06-2026-12-24-606-down.png
- <keep>/finds/after-pictures/FIX.1276/0d28033ac1f3828628742b5015f5816dbe109fbf1274389576198b9f6edb72e7-2026-12-24-606-overview.png

## Closed by the user, 2026-12-24

> Close the tickets that passed verification.

Source: the user to the verification session, after its report of the tickets that passed the screenshot check. Recorded by 98eadd96-ad25-5797-8023-ee0843e66119.
