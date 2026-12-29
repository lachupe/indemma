---
id: "FIX.2183"
kind: "fix"
status: "done"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
track: "Bugfixing"
verification: {"scenario": "a dialog dragged by its title stops beside the right button column"}
topic_plan: "self"
fast_check: "window_move_resize_smoke"
deep_check: "landing gate"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
landed: "01aebeca5eb5 2026-12-29"
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-28", "sha": "224b781a78ba", "verdict": "land", "check": ["window_move_resize_smoke"], "source": "storage/topics/bugfixing-1224b/review-independent-125.md", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "landed": "01aebeca5eb5 2026-12-29"}
user_word: {"quote": "Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.", "day": "2026-12-28", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-29"
---

# FIX.2183 — Two system dialogs (data program, request picture) can be dragged over the tool column while they are open
## Goal and scope

Request: left over by the review of FIX.2115 on 2026-12-28; no words of the user.
Outcome: the two dialogs behave at the tool column as every other window does since FIX.2115, or the ticket says why a system dialog cannot.

## Acceptance

- The dialog that picks the data program and the one that picks a request's picture cannot be left lying over the tool column, or it is shown that the operating system owns their place.
- window_move_resize_smoke covers both, or names why it cannot.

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

28 Dec: fix/2183-dialogs-off-column-1228 @ 224b781a78 holds both dialogs off the tool column while dragged; not yet run on that commit, no picture yet.

## Independent review 2026-12-28 · 224b781a78ba · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-28
- sha: 224b781a78ba
- verdict: land
- check: window_move_resize_smoke
- source: storage/topics/bugfixing-1224b/review-independent-125.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Closed by the user, 2026-12-28

> Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
