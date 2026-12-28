---
id: "FIX.2211"
kind: "fix"
status: "done"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
track: "Hardening"
verification: {"scenario": "a wholly hidden set of exit lines logs no engine error"}
topic_plan: "self"
fast_check: "exit_lines_smoke"
deep_check: "landing gate"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
landed: "e5481ec19b9c 2026-12-28"
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-28", "sha": "ba60ed5c717a", "verdict": "land", "check": ["exit_lines_smoke"], "source": "storage/topics/bugfixing-1224b/review-independent-120.md", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "landed": "e5481ec19b9c 2026-12-28"}
user_word: {"quote": "Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.", "day": "2026-12-28", "source": "the user in the Bugfixing session, on tickets landed on main but not closed", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.2211 — Exit lines: an engine error when every line of a set is hidden, and one late rebuild in the test
## Goal and scope

src/runtime/world/exit_lines.gd:482 opens a surface when any segment is long enough but adds nothing when all are hidden: 'No vertices were added' in the log, nothing seen. Since c998dd79da by reading. Separately exit_lines_smoke was red once at 1494, by reading a timing race (a guess).

Found 28 Dec 2026 in the map tier on main 98a5503365 (release 0.5.1), sorted by reading only; no test was run for the sorting. Notes: storage/topics/bugfixing-1224b/map-tier-reds-98a5503365.md.

## Acceptance

- A wholly hidden set opens no surface, and no such error is in the logs.
- If the 1494 red repeats, the test waits until the lines are built and checks the same as before.

## Validation

exit_lines_smoke, placement_contract_smoke.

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

28 Dec: fix/2211-map-tests-1228 @ ba60ed5c71, 8 of 8 green without cache (rented run 1228-212508-3762523, read by the worker); src change read by Bugfixing; with the independent reviewer (review 120). The older leak of 60 objects is FIX.2223.

## Independent review 2026-12-28 · ba60ed5c717a · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-28
- sha: ba60ed5c717a
- verdict: land
- check: exit_lines_smoke
- source: storage/topics/bugfixing-1224b/review-independent-120.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Closed by the user, 2026-12-28

> Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.

Source: the user in the Bugfixing session, on tickets landed on main but not closed. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
