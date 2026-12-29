---
id: "FIX.2312"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
track: "Bugfixing"
verification: {"scenario": "The three doors in pictures shut and open"}
topic_plan: "self"
fast_check: "a check red before"
deep_check: "landing gate"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
landed: "5925a4f5e984 2026-12-30"
landed_work: "4f63dac24e6a"
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-29", "sha": "9072a1daf007", "verdict": "land", "check": ["rock_door_clear_smoke"], "source": "storage/topics/bugfixing-1224b/review-independent-166.md", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "landed": "5925a4f5e984 2026-12-30"}
user_word: {"quote": "Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets.", "day": "2026-12-28", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-30"
---

# FIX.2312 — Found doors in rock: 7349 south shows bare rock and a plank, the brushwood door of 107235 west and 107238 east hangs in the air when open
## Goal and scope

Request: the rest of FIX.2169, seen in its pictures on 2026-12-29 (storage/topics/bugfixing-1224b/2169-sheet.png); no words of the user.
Outcome: once found, each of the three shows an opening in the rock that its door fills when shut and leaves free when open; nothing hangs in the air.
Depends on: FIX.2169
Constraints: client if possible; unfound nothing shows (ADR 0504); never a single archway (ADR 0427)

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- 7349 south, found: a dark opening in the cliff at the height where the player stands or swims; shut it is filled, open it is free. Why the opening lies inside the rock is named.
- 107235 west and 107238 east, open: the brushwood lies or leans beside the mouth, no pole hangs in the air; shut, it is not wider than the mouth.
- Pictures shut and open; a check that the opening is not covered by rock, red before.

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

29 Dec, pictures judged by Bugfixing (2312-sheet.png): brushwood at 107235 and 107238 is right, shut and open. 7349 south: the opening is free, but its flat one-colour block looks like a board stuck on the cliff: not accepted, second round. The land over 16 other sills is FIX.2331 (bake).

## Independent review 2026-12-29 · 9072a1daf007 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-29
- sha: 9072a1daf007
- verdict: land
- check: rock_door_clear_smoke
- source: storage/topics/bugfixing-1224b/review-independent-166.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Closed by the user, 2026-12-28

> Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
