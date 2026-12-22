---
id: "FIX.1272"
kind: "fix"
status: "needs-verification"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"visual": "North door at East Gate of Bree (120219) is unobstructed by terrain mounding"}
topic_plan: "self"
fast_check: "Focused bake/surround door-clearance rule test"
deep_check: "quick_gate.sh + bake + visual check"
implementers: ["agy-ca702afd"]
landed: "568bf8b6a059 2026-12-19"
stage: "shots"
branch: "fix/1272-bree-north-door-mound-1219@568bf8b6a059fdc6497cd65068b338f632532b2b"
stage_note: "Verifier \u00b7 visual \u00b7 North door at East Gate of Bree (120219) is unobstructed by terrain mounding \u00b7 capture --queue"
requests: ["6c448bea8d8bba87af0d53f833b3b216"]
---

# FIX.1272 — Earth mound blocks north door at East Gate of Bree (120219)
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- North door at East Gate of Bree (120219) is unobstructed by terrain/earth mounding.

Capture rooms: 120219

## Validation

- Focused bake/surround door-clearance rule test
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
- Request `6c448bea8d8bba87af0d53f833b3b216` (2026-12-18T21:49:32.882Z, install `2d367134`), rooms: East Gate of Bree (120219)
  > door to the north is blocked

## Request picture

- `<keep>/finds/request-pictures/6c448bea8d8bba87af0d53f833b3b216.webp` (East Gate of Bree (120219))

## Request link 2026-12-22

the request's words, room and day are this ticket's own; the intake held it for this ticket (requests 6c448bea8d8bba87af0d53f833b3b216)
