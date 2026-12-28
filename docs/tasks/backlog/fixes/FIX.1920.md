---
id: "FIX.1920"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "house, leaf and ground of a front meet, counted over all fronts"}
topic_plan: "self"
fast_check: "test that goes red on a front above its leaf"
deep_check: "picture of 105226 north after the bake"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
landed: "f236545866e1 2026-12-27"
landed_work: "81368e9a0b32"
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-26", "sha": "0ed13f4a91d9", "verdict": "land", "check": ["test_side_kits.py"], "remaining": "on the merge with fix/1754-rest-1226: recount the changed sides, rerun test_side_kits and test_side_frames", "source": "storage/topics/bugfixing-1224b/review-independent-28.md", "held_by": ["Opus reviewer a7dbdd863452399d2 (independent, read only)"], "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "landed": "f236545866e1 2026-12-27"}
user_word: {"quote": "Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.", "day": "2026-12-28", "source": "chat with the session Bugfixing, on the count of landed tickets not closed", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.1920 — 105226 north (Rivendell): the house hangs in the air above its own door leaf, with sky and far land under its walls
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- At 105226 north the house, its door leaf and the ground meet: no sky or far land shows under the walls.
- All house fronts are counted whose leaf stands at another height than the house round it; the count after is 0 or each one is named with its reason.
- way_models_walk_smoke or another test goes red on such a front.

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

2026-12-26, world of nb1226 (main b067bc51a2), eye level, picture storage/rented/results/tmp-bf-nobake-on-main-1226-1226-161929-4133904/pics/d105226n.png (discovery off). The double leaf stands at the room's floor; the timber house round it starts about a leaf's height higher, and the ground ends in an edge right behind the leaf. way_models_walk_smoke is green here: it asks where the way arrives, not whether house, leaf and ground meet. FIX.1748 and FIX.1749 moved this front; whether they caused it is not checked. Cause not looked into.

## Independent review 2026-12-26 · ec66f3f9a9e8 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-26
- sha: ec66f3f9a9e8
- verdict: hold
- check: test_side_kits.py
- remaining: name what lifts each of the four fronts, before/after counts, lower-land and too-low test cases
- source: storage/topics/bugfixing-1224b/review-independent-26.md
- holders: Opus reviewer a7dbdd863452399d2 (independent, read only)
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Independent review 2026-12-26 · 0ed13f4a91d9 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-26
- sha: 0ed13f4a91d9
- verdict: land
- check: test_side_kits.py
- remaining: on the merge with fix/1754-rest-1226: recount the changed sides, rerun test_side_kits and test_side_frames
- source: storage/topics/bugfixing-1224b/review-independent-28.md
- held_by: Opus reviewer a7dbdd863452399d2 (independent, read only)
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Closed by the user, 2026-12-28

> Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.

Source: chat with the session Bugfixing, on the count of landed tickets not closed. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
