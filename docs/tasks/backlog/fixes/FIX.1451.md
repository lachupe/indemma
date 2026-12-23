---
id: "FIX.1451"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "mume-9f"
verification: {"test": "Rock words or no floor words give a road room no ruts, track words keep them"}
topic_plan: "self"
fast_check: "test_road_ruts.py"
deep_check: "tools/quick_gate.sh --landing"
review: {"reviewer": "indemma-reviewer agent, fresh context, wrote none of it", "model": "opus", "day": "2026-12-23", "sha": "10679a01e50d", "verdict": "land", "check": ["test_road_ruts.py"], "source": "<storage>/topics/bugfixing-1223/review-1451.md; review started by the Bugfixing session, which led the builder", "topic": {}, "recorded_by": "8b106d6d-3a5f-5385-ba46-db3b17e390f5"}
implementers: ["8b106d6d-3a5f-5385-ba46-db3b17e390f5", "Sonnet worker of the Bugfixing session", "mume-9f"]
stage: "handed-over"
branch: "fix/bugfixing-bake-1224@c1f8fc92f97a207eb6070ddd837dace134eeeaa5"
worktree: "mume3d-bf-1451"
stage_note: "In the Bugfixing group for the next bake, handed to Bake. Reviewed LAND."
assignment: {"session": "8b106d6d-3a5f-5385-ba46-db3b17e390f5", "name": "mume-9f", "machine": "archalpha", "worktree": "mume3d-bf-1451", "branch": "fix/bugfixing-bake-1224@c1f8fc92f97a207eb6070ddd837dace134eeeaa5", "started": "2026-12-23T23:56:49Z"}
---

# FIX.1451 — 68 Moria road rooms whose words name rock or no floor keep cart ruts
## Goal and scope

Request: none from the user; Big Stabilization, 2026-12-22, evidence below.
Outcome: A ROAD room whose floor words name rock, or no floor at all, gets no cart ruts. A room whose words name tracks keeps them (38060 'cart tracks in the stone floor'). Laid stone floors stay as FIX.1408 left them.
Depends on: none
Constraints: none beyond AGENTS.md

Fact and owner: the floor words (room.floor_words); find the row with tools/facts.py who

## Acceptance

- The 68 listed ROAD rooms are counted again on today's data; those whose words name no track get no ruts.
- 38060 keeps its ruts.
- 37225, 37229 and 37230 (Azaghal's Way) have no joint of flags against ruts.

## Validation

- `test_road_ruts.py`: a Python test on made-up rooms: rock words, no floor words, words that name tracks.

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

## Found 2026-12-22 (Big Stabilization)

FIX.1408 takes the ruts off laid stone floors only. In 68 ROAD rooms room.floor_words finds rock or nothing; 38060 does say 'cart tracks in the stone floor' and must keep them. Owner: the floor words. 27 joints of flags against ruts in Azaghal's Way (37225, 37229, 37230) look patched until then.

## Independent review 2026-12-23 · 10679a01e50d · indemma-reviewer agent, fresh context, wrote none of it

- reviewer: indemma-reviewer agent, fresh context, wrote none of it
- model: opus
- day: 2026-12-23
- sha: 10679a01e50d
- verdict: land
- check: test_road_ruts.py
- source: <storage>/topics/bugfixing-1223/review-1451.md; review started by the Bugfixing session, which led the builder
- recorded_by: 8b106d6d-3a5f-5385-ba46-db3b17e390f5
