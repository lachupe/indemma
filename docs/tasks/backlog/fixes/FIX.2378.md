---
id: "FIX.2378"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "With tickets not shared the start log holds no script error of finds_share.gd"}
topic_plan: "self"
fast_check: "finds_share_smoke"
deep_check: "landing gate"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
landed: "26279f19b331 2026-12-30"
landed_work: "20e4c526b1bc"
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-30", "sha": "26279f19b331", "verdict": "land", "check": ["finds_share_smoke"], "source": "storage/topics/bugfixing-1224b/review-independent-177.md", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "landed": "26279f19b331 2026-12-30"}
user_word: {"quote": "Close all landed tickets.", "day": "2026-12-30", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-30"
---

# FIX.2378 — With tickets not shared the sender of finds writes a script error every few seconds
## Goal and scope

Request: Bugfixing, 2026-12-30, seen in the start log of two capture runs. src/runtime/features/finds_share.gd:685 `send_next()`
puts an untyped empty list into a typed one whenever tickets are not among the things shared and nothing else waits.
The player sees nothing in the game, but the log fills with a script error at every round of the sender.
Outcome: the sender passes such a round without an error.

## Acceptance

- With tickets not shared and an empty outbox `send_next()` writes no error and sends nothing.
- With tickets shared a waiting picture still goes.

## Validation

<Use tools/task_index.py route to link topic acceptance, a fast regression test and deeper coverage or its rationale.
Name the actual checks for this ticket and any required visual or live follow-up.
For test-only proof list exact Python test filenames or smoke names here. Keep unrelated checks outside this section.>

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

## Decisions and evidence

30 Dec: finds_share_smoke red without the cure (script error, scratch-2378-red-1230-052608-3907487), green with it @ 26279f19b3 (fix-bugfixing-nobake-1230c-1230-052608-3907489). On fix/bugfixing-nobake-1230c; the independent review comes with number 177.

## Independent review 2026-12-30 · 26279f19b331 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-30
- sha: 26279f19b331
- verdict: land
- check: finds_share_smoke
- source: storage/topics/bugfixing-1224b/review-independent-177.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Closed by the user, 2026-12-30

> Close all landed tickets.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
