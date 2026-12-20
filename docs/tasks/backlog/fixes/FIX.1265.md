---
id: "FIX.1265"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "agy-ca70"
verification: {"test": "Clicking a player does not leak examine output into the transcript"}
topic_plan: "self"
fast_check: "Focused GDScript transcript/examine suppression smoke test"
deep_check: "quick_gate.sh"
implementers: ["agy-ca702afd"]
stage: "handed-over"
branch: "indemma-libs:fix/1265-quiet-entity-neutral-1219@e4563f99dc5728485a20fe637f30de880dc54e31"
stage_note: "indemma-libs ctest 32/32 PASS; follow-up mume3d test after libs merge"
assignment: {"session": "agy-ca702afd", "machine": "archalpha", "started": "2026-12-18T23:56:22Z", "name": "agy-ca70", "branch": "indemma-libs:fix/1265-quiet-entity-neutral-1219@e4563f99dc5728485a20fe637f30de880dc54e31"}
---

# FIX.1265 — Transcript shows examine output when clicking on a player
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- Clicking on a player to examine them suppresses the examine output from leaking into the main transcript.

## Validation

- `tests/examine_capture_smoke.gd` (or focused transcript/examine suppression smoke test)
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
- Request `bb40f7c8a6960a26a4cb9519b5452d4e` (2026-12-18T21:41:19.086Z, install `2d367134`), rooms: Lodging Foyer (117080)
  > transcript shows examines output when i click on a player
