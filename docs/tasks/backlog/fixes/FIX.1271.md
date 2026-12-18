---
id: "FIX.1271"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"visual": "Mob and prop shadows at East Gate of Bree (120219) render cleanly without stippled diagonal artifacts"}
topic_plan: "self"
fast_check: "Focused shadow/shader material test"
deep_check: "quick_gate.sh + visual check"
implementers: ["agy-ca702afd"]
stage: "gate"
branch: "fix/1271-mob-shadows-1219@1f02f842c23465ade0b509d93d599cf8c7493024"
stage_note: "quick_gate --landing PASS, handover_check OK"
assignment: {"session": "agy-ca702afd", "machine": "archalpha", "started": "2026-12-18T23:58:46Z"}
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
