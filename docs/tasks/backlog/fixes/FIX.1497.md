---
id: "FIX.1497"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "reach_preload_smoke green three times"}
topic_plan: "self"
fast_check: "reach_preload_smoke"
deep_check: "landing gate"
implementers: ["8b106d6d-3a5f-5385-ba46-db3b17e390f5", "Bug fix tickets", "Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
landed: "f031a292e2f8 2026-12-25"
landed_work: "b75823a24294"
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-25", "sha": "b75823a242", "verdict": "land", "check": ["reach_preload_smoke"], "remaining": "a third green run in the final wording; one green run on main", "source": "storage/topics/bugfixing-1224b/review-independent-1497.md", "held_by": ["Opus reviewer a7dbdd863452399d2 (independent, read only)"], "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "landed": "f031a292e2f8 2026-12-25"}
user_word: {"quote": "Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.", "day": "2026-12-28", "source": "chat with the session Bugfixing, on the count of landed tickets not closed", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.1497 — reach_preload_smoke is red on main: plans, frame switch, rooms built in steps
## Goal and scope

Outcome: reach_preload_smoke is green on main by repairing what it holds, or the test is corrected where it holds an old rule.

## Acceptance

- reach_preload_smoke passes on main, three runs in a row, with the cause of each red named.

## Validation

The fast check of the route above.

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

## Evidence 2026-12-22

Found by PERF.206. One run of tests/reach_preload_smoke.gd with the runtime code of main 4d94045b67 is red on: (1) a room is built in a step's frame (33 in 40 steps, 26 in 62); (2) the walk goes into another frame (0 switches); (3) rooms laid from the worker's plans (2, over 100 wanted); (4) a room built in steps equals the room built at once (9 of 160 differ: 2480, 2481, 2423, 2426, 2424, 2425 among them); (5) rooms with bands among them (0); (6) four rooms waiting for their plans, not reached in 60 s, which fails the test. Not among them: 'every room behind a door within 12 steps' (63 of 90), whose rule PERF.206 changes. Causes not looked for. Log: <storage>/tmp/claude/Claude-fixer-PERF.206/PERF.206/tests-3/base-preload.log

## State 2026-12-24

The smoke's outdated expectations are repaired on fix/1497-reach-preload-red-1224 @ f031a292e2 (one run: all green but one check). The one red check is a real gap of the game, filed as FIX.1661; the check stays strict, so this branch waits for that cure. Then: merge main, three green runs, review, landing gate.

## Independent review 2026-12-25 · ce9cb8fd92 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-25
- sha: ce9cb8fd92
- verdict: hold
- check: reach_preload_smoke
- remaining: no room laid from a worker's plan is compared any more; the cause of the old red '0 bands' is assumed
- source: storage/topics/bugfixing-1224b/review-independent-1497.md
- holders: Opus reviewer a7dbdd863452399d2 (independent, read only)
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Independent review 2026-12-25 · b75823a242 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-25
- sha: b75823a242
- verdict: land
- check: reach_preload_smoke
- remaining: a third green run in the final wording; one green run on main
- source: storage/topics/bugfixing-1224b/review-independent-1497.md
- held_by: Opus reviewer a7dbdd863452399d2 (independent, read only)
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Note 2026-12-25

2026-12-25 (Bugfixing): third uncached green run of reach_preload_smoke at b75823a242 (fix-1497-green-1225-1225-082601-1950473, 196 s), after 081147 and 082002. Handed over for landing (63670661d62a). Left: one green run on main.

## Closed by the user, 2026-12-28

> Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.

Source: chat with the session Bugfixing, on the count of landed tickets not closed. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
