---
id: "FIX.2485"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
requests: ["FIX.2240"]
verification: {"test": "Covering smokes pass and pictures show no panel in a dug passage"}
topic_plan: "self"
fast_check: "face_opening_smoke"
deep_check: "stairs_in_sight_smoke, hidden_flight_smoke, one picture run"
landed: "5cf567d085b3 2027-01-01"
landed_work: "27e6933bdc2b"
implementers: ["2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "Bugfixing"]
review: {"reviewer": "independent reviewer of review 416", "model": "Claude Opus 5.6", "day": "2027-01-01", "sha": "0821cb0411", "verdict": "land", "check": ["face_opening_smoke"], "source": "<storage>/topics/bugfixing-1230/review-392-397.md", "landed": "5cf567d085b3 2027-01-01", "topic": {}, "recorded_by": "2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a"}
closed: "2027-01-01"
---

# FIX.2485 — A dark panel stands across a stair's doorway in a dug passage
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- No dark panel stands where the cave shell digs a stair passage through to the next room.
- No new hole to the outside, to nothing or into another room; ways not found stay closed.

## Validation

Test-only checks: `face_opening_smoke` (no dark in a dug passage), `stairs_in_sight_smoke` and `hidden_flight_smoke` (the other side). One picture run of dug and built stairs.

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

## Note 2026-12-31

Seen by Bugfixing on 31 Dec in room 5426 looking east: the dark that stands behind an opened stair (FIX.2240) stands free across the doorway where the cave shell digs the passage on to the next room. No user report. Client only, no bake. Accept: no such panel in a dug passage, no hole opened elsewhere, unfound ways stay closed.

## Independent review 2027-01-01 · 5cf567d085 · Reviews (Antigravity)

- reviewer: Reviews (Antigravity)
- model: Gemini Neon
- day: 2027-01-01
- sha: 5cf567d085
- verdict: land
- check: face_opening_smoke
- source: <storage>/topics/bugfixing-1230/reviews/review-373.md
- recorded_by: 2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a

## Independent review 2027-01-01 · 0821cb0411 · independent reviewer of review 416

- reviewer: independent reviewer of review 416
- model: Claude Opus 5.6
- day: 2027-01-01
- sha: 0821cb0411
- verdict: land
- check: face_opening_smoke
- source: <storage>/topics/bugfixing-1230/review-392-397.md
- recorded_by: 2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a
