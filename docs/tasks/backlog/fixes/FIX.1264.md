---
id: "FIX.1264"
kind: "fix"
status: "needs-verification"
priority: "P0"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "Clicking a mob opens one examine window with properly wrapped text and no vertical distortion"}
topic_plan: "self"
fast_check: "Focused GDScript examine window smoke test"
deep_check: "quick_gate.sh + visual check"
implementers: ["agy-ca702afd"]
landed: "a4463354da62 2026-12-19"
stage: "live"
branch: "fix/1264-examine-windows-1219@a4463354da6236dcd034a5c0ec289becc7e284ae"
stage_note: "Coordinator \u00b7 test-only proof unavailable, check scope and named tests in Validation"
---

# FIX.1264 — Clicking a mob opens two examine windows and big window distorts right-side text vertically
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- Clicking a mob opens exactly one examine window (never two simultaneously).
- Examine window right-side text wraps horizontally without vertical character stacking or distortion.

## Validation

- `tests/first_person_smoke.gd`
- `tests/room_card_smoke.gd`
- `tests/examine_popup_smoke.gd` (or focused examine window smoke test)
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
- Request `128622edb3f87a4529ffeada2b119900` (2026-12-18T21:39:37.245Z, install `2d367134`), rooms: The Prancing Pony Lounge (117610)
  > Clicking on a mob opened two examine windows at the same time. Small one and a bit one. Big one also has distorted right side, where some text is presented vertically

## Request picture

- `<keep>/finds/request-pictures/128622edb3f87a4529ffeada2b119900.webp` (The Prancing Pony Lounge (117610))
