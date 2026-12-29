---
id: "FIX.2292"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
track: "Bugfixing"
verification: {"scenario": "A room built at once leaves no waiting entry"}
topic_plan: "self"
fast_check: "a smoke red before"
deep_check: "landing gate"
---

# FIX.2292 — A room built at once still counts as unfinished until a later sweep
## Goal and scope

Request: found 2026-12-29 by the House kit partner (HKP-P2D-2, storage/topics/house-kit-proofread-1229/findings.md); by reading.
Outcome: RoomLadder.build_now() leaves no waiting entry behind for a room it finished.
Depends on: none
Constraints: client only, no bake

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- After build_now() of a room without waits, idle() is true and busy_reasons() is empty at once (red before).

## Validation

A smoke on RoomLadder.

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
