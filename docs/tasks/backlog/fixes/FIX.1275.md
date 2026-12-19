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
