---
id: "FIX.1265"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "Stabilize lead (agy-ca702afd)"
verification: {"test": "Clicking a player does not leak examine output into the transcript"}
topic_plan: "self"
fast_check: "Focused GDScript transcript/examine suppression smoke test"
deep_check: "quick_gate.sh"
stage: "handed-over"
branch: "indemma-libs:main@e4563f99dc5728485a20fe637f30de880dc54e31"
worktree: "mume3d"
stage_note: "Merged to indemma-libs origin/main e4563f99dc (ctest 32/32 PASS); awaits mume3d libmumecore_godot.so rebuild & follow-up test"
assignment: {"session": "agy-ca702afd", "name": "Stabilize lead (agy-ca702afd)", "machine": "archalpha", "worktree": "mume3d", "branch": "indemma-libs:main@e4563f99dc5728485a20fe637f30de880dc54e31", "started": "2026-12-20T09:56:39Z"}
implementers: ["Stabilize lead (agy-ca702afd)", "agy-ca702afd"]
review: {"reviewer": "indemma-reviewer-large (review round 0102, fresh read-only agent)", "model": "opus", "day": "2027-01-02", "sha": "indemma-libs:e4563f99dc", "verdict": "land", "check": ["indemma-libs:TestTradeLines"], "remaining": "no live click repeated; ctest not run by the reviewer", "source": "<storage>/topics/reviews-0102/review-live-six.md", "topic": {}, "recorded_by": "152358c2-323a-54a0-9d6f-df15eb9a95ad"}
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

## Independent review 2027-01-02 · indemma-libs:e4563f99dc · indemma-reviewer-large (review round 0102, fresh read-only agent)

- reviewer: indemma-reviewer-large (review round 0102, fresh read-only agent)
- model: opus
- day: 2027-01-02
- sha: indemma-libs:e4563f99dc
- verdict: land
- check: indemma-libs:TestTradeLines
- remaining: no live click repeated; ctest not run by the reviewer
- source: <storage>/topics/reviews-0102/review-live-six.md
- recorded_by: 152358c2-323a-54a0-9d6f-df15eb9a95ad
