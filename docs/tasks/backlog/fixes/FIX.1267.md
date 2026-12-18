---
id: "FIX.1267"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "Effects cast on the player trigger lower-right effect notifications"}
topic_plan: "self"
fast_check: "Focused GDScript lower-right HUD effect notice smoke test"
deep_check: "quick_gate.sh"
implementers: ["agy-ca702afd"]
stage: "gate"
branch: "fix/1267-effect-notices-1219@fe4a66cf833751fc82a3fe072ac844dc3a2b3fac"
stage_note: "quick_gate --landing PASS, handover_check OK"
assignment: {"session": "agy-ca702afd", "machine": "archalpha", "started": "2026-12-18T23:42:00Z"}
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
