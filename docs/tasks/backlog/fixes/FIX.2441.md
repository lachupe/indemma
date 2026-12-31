---
id: "FIX.2441"
kind: "fix"
status: "done"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
track: "Bugfixing"
verification: {"scenario": "request_picture_smoke: a waiting ticket is told after a restart, once, never filed"}
topic_plan: "self"
fast_check: "request_picture_smoke"
deep_check: "landing gate"
landed: "7c799c1621ae 2026-12-31"
landed_work: "2e3b7bc50798"
implementers: ["2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "Bugfixing"]
review: {"reviewer": "Reviews (Antigravity)", "model": "Neon", "day": "2026-12-31", "sha": "2e3b7bc507", "verdict": "land", "check": ["request_picture_smoke"], "source": "<storage>/topics/bugfixing-1230/review-340.md", "landed": "7c799c1621ae 2026-12-31", "topic": {}, "recorded_by": "a0e895b6-df63-46c6-abb0-413419ccc780"}
closed: "2026-12-31"
---

# FIX.2441 — Quitting the client while a ticket waits for the consent or picture answer loses the ticket without a word
## Goal and scope

Request: a ticket waiting for the consent or picture answer is lost at quit.
Outcome: its text is kept on this computer only and told at the next start. Client only, no bake.
Constraints: nothing leaves the machine before a yes; no ticket text goes into a log.

## Acceptance

- A ticket waiting at quit is told with its text at the next start, once.
- Nothing is filed or sent before a yes.

## Validation

Smoke: request_picture_smoke, finds_share_smoke.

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

## Note 2026-12-30

Found 2026-12-30 in FIX.2426 part 2 (review 313, question 4). Every other way a ticket is dropped is told in the transcript with its text (finds_share.gd drop_ticket()). At quit the lists held, asking and the entries waiting for the screen grab are only in memory. Rule to try: they are written down at quit, on this computer only, and at the next start told with their text or asked again; nothing leaves the machine before a yes. Client, no bake.

## Independent review 2026-12-31 · 41a4125ce5 · Reviews (Antigravity)

- reviewer: Reviews (Antigravity)
- model: Neon
- day: 2026-12-31
- sha: 41a4125ce5
- verdict: land
- check: request_picture_smoke
- source: <storage>/topics/bugfixing-1230/review-334.md
- recorded_by: a0e895b6-df63-46c6-abb0-413419ccc780

## Independent review 2026-12-31 · 2e3b7bc507 · Reviews (Antigravity)

- reviewer: Reviews (Antigravity)
- model: Neon
- day: 2026-12-31
- sha: 2e3b7bc507
- verdict: land
- check: request_picture_smoke
- source: <storage>/topics/bugfixing-1230/review-340.md
- recorded_by: a0e895b6-df63-46c6-abb0-413419ccc780
