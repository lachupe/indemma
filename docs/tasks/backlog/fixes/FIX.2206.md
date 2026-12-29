---
id: "FIX.2206"
kind: "fix"
status: "done"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
track: "Hardening"
verification: {"scenario": "the torch of 2300 hangs beside the east way, not in it"}
topic_plan: "self"
fast_check: "hung_ways_smoke"
deep_check: "landing gate and pictures"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
landed: "1dd7651aa3c5 2026-12-29"
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-29", "sha": "7a4fc1644d9a", "verdict": "land", "check": ["hung_ways_smoke"], "source": "storage/topics/bugfixing-1224b/review-independent-134.md", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "landed": "1dd7651aa3c5 2026-12-29"}
user_word: {"quote": "Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.", "day": "2026-12-28", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-29"
---

# FIX.2206 — Room 2300: a wall torch stands in the mouth of the east way
## Goal and scope

hung_ways_smoke: torch at side 2, 1 of 1080 pieces. FIX.1764 had cured this room, so a later change reopened it; the suspect is FIX.1927 (147a51aefb, a piece moved off the rock after seating), a guess. No bake.

Found 28 Dec 2026 in the map tier on main 98a5503365 (release 0.5.1), sorted by reading only; no test was run for the sorting. Notes: storage/topics/bugfixing-1224b/map-tier-reds-98a5503365.md.

## Acceptance

- The torch hangs on the wall beside the way, and no hung piece of the map stands in a way.
- The order of seating and moving off the rock is right by rule, not for one room.
- hung_ways_smoke is green. The smoke's checks stay as strict as they are; loosening one needs the user.

## Validation

hung_ways_smoke; a picture of 2300 looking east.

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

## Independent review 2026-12-29 · 7a4fc1644d9a · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-29
- sha: 7a4fc1644d9a
- verdict: land
- check: hung_ways_smoke
- source: storage/topics/bugfixing-1224b/review-independent-134.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Closed by the user, 2026-12-28

> Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
