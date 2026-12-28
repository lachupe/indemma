---
id: "FIX.1932"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "pictures of 9280 and 5113 show a whole floor to the rock, and the red test turns green"}
topic_plan: "self"
fast_check: "the new test of the cure"
deep_check: "pictures of 9280 and 5113"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
landed: "f236545866e1 2026-12-27"
landed_work: "81368e9a0b32"
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-26", "sha": "c71329bbe3e3", "verdict": "land", "check": ["test_cave_shell.py"], "remaining": "Look after the 7k bake (9280, 5113); the rest of 1191 points past the cap not split; source of BED_PAST 0.25 to write down.", "source": "storage/topics/bugfixing-1224b/review-independent-34.md", "held_by": ["Opus reviewer a7dbdd863452399d2 (independent, read only)"], "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "landed": "f236545866e1 2026-12-27"}
user_word: {"quote": "Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.", "day": "2026-12-28", "source": "chat with the session Bugfixing, on the count of landed tickets not closed", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.1932 — A cave room's floor is torn at its rim and shows a black wedge, seen from above (9280, 5113)
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- In 9280 and 5113 the cave floor meets the rock without a black wedge or a torn rim.
- Every room with the same cause is counted and cured by one rule, no list of rooms.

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

## Seen

2026-12-26, world of nb1226. 9280 from above (storage/rented/results/fix-1787-room-9280-1226-1226-171839-1352212/pics/a9280.png): the lit floor runs out in jagged pieces over the rock on the south and east sides, with a black straight-edged wedge in it; no rock rim stands there. 5113 (storage/rented/results/tmp-bf-nobake-on-main-1226-1226-164928-549136/pics/h5113.png): the same jagged pieces along the north wall. At eye level the walls stand, with narrow dark slits at the foot (n9280, s9280). Cause not looked into; FIX.655 had a torn cave shell elsewhere. Count the class first.

## Independent review 2026-12-26 · 0ed13f4a91d9 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-26
- sha: 0ed13f4a91d9
- verdict: hold
- check: test_cave_shell.py
- remaining: the bed must end on the cap's line, two more checks
- source: storage/topics/bugfixing-1224b/review-independent-28.md
- holders: Opus reviewer a7dbdd863452399d2 (independent, read only)
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Independent review 2026-12-26 · c71329bbe3e3 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-26
- sha: c71329bbe3e3
- verdict: land
- check: test_cave_shell.py
- remaining: Look after the 7k bake (9280, 5113); the rest of 1191 points past the cap not split; source of BED_PAST 0.25 to write down.
- source: storage/topics/bugfixing-1224b/review-independent-34.md
- held_by: Opus reviewer a7dbdd863452399d2 (independent, read only)
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Closed by the user, 2026-12-28

> Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.

Source: chat with the session Bugfixing, on the count of landed tickets not closed. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
