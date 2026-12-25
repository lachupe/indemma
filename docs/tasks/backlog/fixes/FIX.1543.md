---
id: "FIX.1543"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "the held set names the wall paintings' own material on a quad"}
topic_plan: "self"
fast_check: "tests/warm_kinds_smoke.gd"
deep_check: "tests/architecture_smoke.gd"
landed: "18281949d3a7 2026-12-23"
landed_work: "18281949d3a7"
implementers: ["Shader", "a0f3e61f-8aa3-52d3-afe6-f36ffda03312"]
review: {"reviewer": "reviewer", "model": "sonnet", "day": "2026-12-23", "sha": "18281949d3a7", "verdict": "land", "check": ["warm_kinds_smoke"], "remaining": "no play run with a real wall painting", "source": "/home/aza/mume/storage/topics/shaders-1221/landed-1223-review.md", "landed": "18281949d3a7 2026-12-23", "topic": {}, "recorded_by": "a0f3e61f-8aa3-52d3-afe6-f36ffda03312"}
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# FIX.1543 — Wall paintings laid on a wall draw a shader pipeline the warm-up does not hold
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- The shader warm-up holds the material a wall painting is drawn with, on the quad it is laid on.
- warm_kinds_smoke finds no kind missing on bake2's world.

## Validation

- tests/warm_kinds_smoke.gd (green on bake2 with the held line, 2026-12-23)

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

## Note 2026-12-23

Fresh review 12-23 (Opus): LAND once warm_kinds_smoke is green; no defects. Branch fix/warm-paintings-1223 @ 69621fd2db on land/bake2; rebase on main after bake2. If the smoke is red on other lines, those predate the branch: run tools/warm_kinds.sh.

## Independent review 2026-12-23 · 18281949d3a7 · reviewer

- reviewer: reviewer
- model: sonnet
- day: 2026-12-23
- sha: 18281949d3a7
- verdict: land
- check: warm_kinds_smoke
- remaining: no play run with a real wall painting
- source: /home/aza/mume/storage/topics/shaders-1221/landed-1223-review.md
- recorded_by: a0f3e61f-8aa3-52d3-afe6-f36ffda03312

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
