---
id: "FIX.2028"
kind: "fix"
status: "done"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "Gate room 3902 is found built on every repeated run, by a condition or by curing the cause"}
topic_plan: "self"
fast_check: "town_sides_smoke"
deep_check: "quick_gate.sh --landing"
implementers: ["Bugfixing Ten 1227", "Sonnet worker fix-2028", "ded4d561-b1d6-4c56-a017-a64247ae6413"]
landed: "67efb4ac06f9 2026-12-28"
landed_work: "e8dffe2b7985"
review: {"reviewer": "Opus reviewer ae327460290f42766 (independent, read only)", "model": "opus", "day": "2026-12-28", "sha": "6aa5af2f2b91", "verdict": "land", "check": ["town_sides_smoke"], "source": "storage/bugfixing-ten-1227/review.md, Round 3", "topic": {}, "recorded_by": "ded4d561-b1d6-4c56-a017-a64247ae6413", "landed": "67efb4ac06f9 2026-12-28"}
proven: "c2ca5406a2fa 2026-12-28 town_sides_smoke"
proof_landing: "67efb4ac06f9 2026-12-28"
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.2028 — town_sides_smoke now and then finds the gate room 3902 not built
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- The cause that gate room 3902 is now and then not built is named with evidence.
- The test waits for the room to be built, or the cause is cured; no longer fixed wait. Repeated runs of town_sides_smoke pass.

## Validation

Test-only proof: town_sides_smoke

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

## Note 2026-12-27

Control run 3 of 4 on plain main 27155dae67 (arch, 2026-12-27, job control-town-main-1227) failed the check '3902 Gate in the Palisade (door) west is built' (tests/town_sides_smoke.gd:76) with no script error. Not investigated. Guess, not proven: the room is not built within the frames the test waits. Split from FIX.2013, whose two causes are others. Outcome: the test waits for the room to be built, or the cause that it is not built is found; not a longer fixed wait.

## Independent review 2026-12-28 · 67efb4ac06f9 · Opus reviewer ae327460290f42766 (independent, read only)

- reviewer: Opus reviewer ae327460290f42766 (independent, read only)
- model: opus
- day: 2026-12-28
- sha: 67efb4ac06f9
- verdict: land
- check: town_sides_smoke
- remaining: repeated runs are owed
- source: storage/bugfixing-ten-1227/review.md
- recorded_by: ded4d561-b1d6-4c56-a017-a64247ae6413

## Independent review 2026-12-28 · 6aa5af2f2b91 · Opus reviewer ae327460290f42766 (independent, read only)

- reviewer: Opus reviewer ae327460290f42766 (independent, read only)
- model: opus
- day: 2026-12-28
- sha: 6aa5af2f2b91
- verdict: land
- check: town_sides_smoke
- source: storage/bugfixing-ten-1227/review.md, Round 3
- recorded_by: ded4d561-b1d6-4c56-a017-a64247ae6413

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
