---
id: "FIX.2124"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
implementers: ["Live session bugs"]
landed: "indemma-libs:9601f3444526 2026-12-28"
review: {"reviewer": "hardening-review-libs", "model": "claude-opus-5-6", "day": "2026-12-28", "sha": "indemma-libs:2c52108e6fa8", "verdict": "land", "check": ["indemma-libs:TestSpeech"], "source": "<storage>/readings/hardening-five-1227/review-libs-1228.md", "topic": {}, "recorded_by": "1d3cc1f5-008d-4257-be83-b46dd4ebb562", "landed": "indemma-libs:9601f3444526 2026-12-28"}
closed: "2026-12-28"
---

# FIX.2124 — A tell whose closing tag comes on the next line loses its mark or goes missing in the Log
## Goal and scope

Request: found by the review of FEAT.820, 2026-12-28 (read in the code and confirmed with a probe; not reported by the user).
Outcome: a message ends where its tag closes, wherever the tag stands. When MUME puts `</tell>` alone on a line or at the start of the next one, the tell lost its mark in Log.Line, was glued to the next line, or was missing from the Log.
Depends on: none
Constraints: FIX.2079: a wrapped message stays one line, with no extra line within or after.

Fact and owner: indemma-libs mumexmlparser.cpp and LineTags.cpp

## Acceptance

- A tell whose closing tag stands on the next line is one Log line with its tell tag, whatever follows: a prompt, text, or a fight line.
- What follows the closing tag is a line of its own.

## Validation

indemma-libs: TestMumeCore, TestFrontend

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

## Independent review 2026-12-28 · indemma-libs:2c52108e6fa8 · hardening-review-libs

- reviewer: hardening-review-libs
- model: claude-opus-5-6
- day: 2026-12-28
- sha: indemma-libs:2c52108e6fa8
- verdict: land
- check: indemma-libs:TestSpeech
- source: <storage>/readings/hardening-five-1227/review-libs-1228.md
- recorded_by: 1d3cc1f5-008d-4257-be83-b46dd4ebb562
