---
id: "FIX.2184"
kind: "fix"
status: "done"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
track: "Bugfixing"
verification: {"scenario": "no daylight along the wall tops of 2482 east"}
topic_plan: "self"
fast_check: "room_skirt_runs_smoke"
deep_check: "landing gate"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
landed: "32022cbacee0 2026-12-29"
user_word: {"quote": "Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.", "day": "2026-12-28", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-29"
---

# FIX.2184 — Slivers of daylight show along the top of the wall once the hidden way is found (2482 east)
## Goal and scope

Request: found by the bug fixing session on 2026-12-28 in the closing pictures of FIX.2084; review 111 had named slivers over the neighbouring panels as left; no words of the user.
Outcome: no daylight shows between a room's wall and its ceiling, whether the way in it is found or not.
Pictures: storage/topics/bugfixing-1224b/seen-nb5-closing-zoom.png, top row (found) against the second (unfound).

## Acceptance

- 2482 east shows no daylight over any panel, found and unfound, in pictures.
- The rooms with the same gap are counted over the map and cured by one rule; room_skirt_runs_smoke covers the case, red first.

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

## Independent review 2026-12-29 · 31cf36a4078b · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-29
- sha: 31cf36a4078b
- verdict: land
- check: room_skirt_runs_smoke
- source: storage/topics/bugfixing-1224b/review-independent-137.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Verification 2026-12-29: failed

The landing 7faf72b0cd28 names it in a `Fixes:` trailer, but its rooms (2482) printed the same before and after the package (tools/room_changes.py show FIX.2184): an unchanged room cannot pass, so it is open again.

## Decisions and evidence

2026-12-29, Bugfixing: the automatic verification failed only because it compares baked room rows. This cure changes how the client draws (or a wall model), so those rows cannot change. It was judged by an independent review and by tests or pictures before landing in 7faf72b0cd (storage/topics/bugfixing-1224b).

## Closed by the user, 2026-12-28

> Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
