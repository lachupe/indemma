---
id: "FIX.1275"
kind: "fix"
status: "needs-verification"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"visual": "Floor of Barazinbar (72) renders cleanly without dark circular layered mesh artifact"}
topic_plan: "self"
fast_check: "Focused room/prop/shadow geometry rule test"
deep_check: "quick_gate.sh + bake + visual check"
implementers: ["agy-ca702afd"]
landed: "0995c4b496f7 2026-12-19"
stage: "shots"
branch: "fix/1275-barazinbar-ground-mesh-1219@0995c4b496f7806aa7b4c3ad749ad43bb42e4c33"
stage_note: "Verifier \u00b7 visual \u00b7 Floor of Barazinbar (72) renders cleanly without dark circular layered mesh artifact \u00b7 capture --queue"
requests: ["5290c84fccdbee1ba825f06c63362e02"]
---

# FIX.1275 — Dark circular translucent mesh artifact on the ground in Barazinbar (72)
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- Floor of Barazinbar (72) renders cleanly without the dark circular layered translucent mesh artifact.

Capture rooms: 72

## Validation

- Focused room/prop/shadow geometry rule test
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
- Request `5290c84fccdbee1ba825f06c63362e02` (2026-12-18T22:47:04.812Z, install `10947ad3`), rooms: Barazinbar (72)
  > whats this on the ground?

## Request picture

- `<keep>/finds/request-pictures/5290c84fccdbee1ba825f06c63362e02.webp` (Barazinbar (72))

## Pictures read 2026-12-22

A fresh verifier read the pictures of 2026-12-19 (<storage>/ticket-shots/stabilize-nobake-1219/laptop and its two retake folders; full text in <storage>/topics/stabilize-1221/VERDICTS-1222.md). Reading: fail: no: the big dark polygons in the middle are gone, but a brown see-through ring still arcs over the floor and the stair, with torn dark shards left, right and at the bottom (fix1275_72_barazinbar). View wanted: room 72, the whole floor from above. Not applied as a verdict: tools/verify_tickets.py takes only its own capture as evidence, and these were custom views, so stage and status stay.

## Request link 2026-12-22

the request's words, room and day are this ticket's own; the intake held it for this ticket (requests 5290c84fccdbee1ba825f06c63362e02)

## Evidence check 2026-12-23 (Stabilize, Sonnet reviewer; read on main 53801977dd)

NOT-FIXED fix: 0995c4b496; check: tests/shell_open_smoke.gd (read only via commit) why: storage/ticket-shots/stabilize-nobake-1219/laptop/fix1275_72_barazinbar.png (taken 12-19 11:15, after the fix; I opened it) still shows a dark see-through ring arcing over the floor and stair of room 72, with torn dark shards left, right and bottom. No later commit names the fault. not checked: a fresh picture of today's main (window_roofs.gd changed on 12-20..12-22, so it could differ).
