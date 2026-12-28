---
id: "FIX.1707"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"visual": "109512 up, 109516 and 109517 west: the holes of the Warrens open and do not end in rock"}
topic_plan: "self"
fast_check: "way_placement_smoke"
deep_check: "landing gate and the picture or count named in the verification"
landed: "e87bfed486f7 2026-12-26"
landed_work: "cae9b2db9549"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-27", "sha": "92aa665e35", "verdict": "land", "check": ["test_cave_shell_ways.py"], "remaining": "views of 109512 up, 109516, 109517 west", "source": "storage/topics/bugfixing-1224b/review-independent-66.md", "landed": "e87bfed486f7 2026-12-26", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
user_word: {"quote": "Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.", "day": "2026-12-28", "source": "chat with the session Bugfixing, on the count of landed tickets not closed", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.1707 — Troll Warrens: the hole from 109512 up to 109516 is about 6 off its climb
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- 109512 up, 109516 and 109517 west: the holes of the Warrens open and do not end in rock.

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

## Note 2026-12-25

Found by the Bake session in nb1225, 2026-12-25. The hole of the passage 109512 > 109516 lies 6.2 away from its climb: the room above (109516) covers only the east half of the room below. The bake did not stop on it. Older repair of the same way: MAPEDIT.1212. Outcome: hole and climb meet inside both rooms. Needs a bake; no picture taken yet. Source: <storage>/bake-review-1221/STATE-bake-workers.md, 07:46 on 12-25.

## Independent review 2026-12-25 · 18b5bbcba327 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-25
- sha: 18b5bbcba327
- verdict: hold
- check: test_cave_shell_ways.py
- remaining: toward_words has no effect in the real room: delete it, and test with the room's own way down
- source: storage/topics/bugfixing-1224b/review-independent-1707.md
- holders: Opus reviewer a7dbdd863452399d2 (independent, read only)
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Independent review 2026-12-25 · 92aa665e35c0 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-25
- sha: 92aa665e35c0
- verdict: land
- check: test_cave_shell_ways.py
- source: storage/topics/bugfixing-1224b/review-independent-1707.md
- held_by: Opus reviewer a7dbdd863452399d2 (independent, read only)
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Capture

Capture rooms: 109512, 109516, 109517

## Decisions and evidence

2026-12-26, Bugfixing, pictures on main d8e79d7a0e (storage/rented/results/main-1226-024332-727952/pics): 109512, 109516 and 109517 seen from above only: the stair stands in 109516, but whether the holes open cannot be judged from above. Needs eye-height views.

## Independent review 2026-12-27 · 92aa665e35 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-27
- sha: 92aa665e35
- verdict: land
- check: test_cave_shell_ways.py
- remaining: views of 109512 up, 109516, 109517 west
- source: storage/topics/bugfixing-1224b/review-independent-66.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Closed by the user, 2026-12-28

> Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.

Source: chat with the session Bugfixing, on the count of landed tickets not closed. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
