---
id: "FIX.1922"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "no two neighbouring pieces of a wall stand apart, counted over the whole map"}
topic_plan: "self"
fast_check: "rule test on the wall pieces"
deep_check: "pictures of 102075 north, 9204 east, 37927 north after the bake"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-28", "sha": "a9eb107abf0b", "verdict": "land", "check": ["side_fill_smoke"], "source": "storage/topics/bugfixing-1224b/review-independent-131.md", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "landed": "4df3957dd453 2026-12-29"}
landed: "4df3957dd453 2026-12-29"
user_word: {"quote": "Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.", "day": "2026-12-28", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-29"
---

# FIX.1922 — 102075 north: dark upright gaps stand open between the wall pieces of a closed stone wall
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- Wall pieces of this rubble kit that stand beside each other meet: no upright gap at 102075 north or at 9204 east (FIX.1669).
- The class is counted over the whole map before and after, and a rule test holds it.
- 37927 north: the doorway is open over its whole height, no wall of the higher room stands in its upper half (FIX.1669).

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

2026-12-26, world of nb1226 (main b067bc51a2), eye level, picture storage/rented/results/tmp-bf-nobake-on-main-1226-1226-161929-4133904/pics/b102075.png: three upright gaps over both courses, the widest at the right. Also thin loose lines over the cornice. Whether older worlds show it is not checked. Cause not looked into.

## Seen in the new world

The same upright gap stands at 9204 east, right of the arch (FIX.1669's second acceptance line, storage/rented/results/tmp-bf-nobake-on-main-1226-1226-163609-247617/pics/f9204_90.png), so it is one fault of the rubble wall kit's pieces in several rooms, not one of room 102075. Count the class first: all sides of this kit where two neighbouring pieces do not meet.

## Independent review 2026-12-26 · ec66f3f9a9e8 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-26
- sha: ec66f3f9a9e8
- verdict: land
- check: test_wall_kit_culling.py
- remaining: only together with the eight turned models, their stand-ins and a green run
- source: storage/topics/bugfixing-1224b/review-independent-26.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Question for the user

- May the three unfinished wall models of the other session be replaced in the store with our finished ones?

## Decisions and evidence

28 Dec, the user, asked whether our finished set may replace the three unfinished wall models of 24 Dec in the shared store: "Yes, please, replace". One set of eight files for FIX.1469, 1681 and 1922, branch fix/1469-wall-bands-1228.

## Independent review 2026-12-28 · a9eb107abf0b · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-28
- sha: a9eb107abf0b
- verdict: land
- check: side_fill_smoke
- source: storage/topics/bugfixing-1224b/review-independent-131.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Note 2026-12-29

Seen on main 53af619a02, 2026-12-28 picture x1538a: 37927 north still has a block of the higher room's wall hanging in the upper half of the doorway; 37926 south and 37905 north are open (x1538b, x1538c). MAPEDIT.1538 is closed; this ticket carries what is left. Pictures: <storage>/rented/results/main-1228-213437-4040279/pics.

## Closed by the user, 2026-12-28

> Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
