---
id: "FIX.2186"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
track: "Hardening"
verification: {"scenario": "no porch lamp and no lit window marks a hidden way before it is found; both show once it is"}
topic_plan: "self"
fast_check: "a smoke red before the cure"
deep_check: "landing gate and night pictures"
---

# FIX.2186 — A porch lamp and lit windows show where a secret way is
## Goal and scope

Request: filed with the title only; rooms and author not named. Case and count to be found first.
Outcome: no porch lamp, lit window or other light points at a hidden way before it is found (ADR 0504); ways the rooms describe openly keep theirs.

## Acceptance

- Unfound: no porch lamp and no lit window that marks the hidden way. Found, or discovery off: both show.
- An openly described way (covered: false) keeps its lamp and window.
- The places are counted over the whole map; the cure is a rule with a test red before it.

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
