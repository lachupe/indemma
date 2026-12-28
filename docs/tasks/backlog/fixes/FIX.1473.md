---
id: "FIX.1473"
kind: "fix"
status: "done"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "From Among Long Grass 1378, stored request camera, no pale torn shard on the south-east bank and no live tree trunk without its crown to the north-west"}
topic_plan: "self"
fast_check: "rule test of the cause, unrun while runs are closed"
deep_check: "not needed beyond the picture from the stored camera"
implementers: ["98eadd96-ad25-5797-8023-ee0843e66119", "Bugfixing", "Tickets Verification", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "fixer-1473"]
landed: "8d8984495c88 2026-12-27"
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-26", "sha": "a85a51136a4e", "verdict": "land", "check": ["test_desolation.py"], "remaining": "the picture of 1162 after the bake", "source": "storage/topics/bugfixing-1224b/review-independent-1473b.md", "held_by": ["Opus reviewer a7dbdd863452399d2 (independent, read only)"], "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "landed": "8d8984495c88 2026-12-27"}
user_word: {"quote": "Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.", "day": "2026-12-28", "source": "chat with the session Bugfixing, on the count of landed tickets not closed", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.1473 — 1378: pale torn shards at the south-east bank and two dark trunks without crowns to the north-west
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- From the stored camera of request 8374f7f73ebadac0319322d008e30b8e (room 1378) no pale torn shard stands on the south-east bank.
- From the same camera no trunk without a crown stands to the north-west unless it is a tree meant to be dead.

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

## Note 2026-12-24

2026-12-24, fixer in mume3d-refix-h: no code change, nothing run (runs and screenshots closed). Read from the FIX.1191 pictures of 2026-12-22 (release v0.3.0, under <keep>/finds/after-pictures/FIX.1191/) and from data. Trunks: most likely by design. Room 1162 Burnt Grass, north of 1378, has cover accent burned_trees few (2 to 5 pieces, data/world/cover.json) with state burnt, from the burned_trees row of data/vocab/desolation_words.json (mark burned plus the word tree). Its words say the remains of a tall tree LIE among the ashes, so whether standing trunks belong there is a design choice; changing the row needs a bake. Not confirmed on screen that the two trunks are these pieces. Shards: cause not found; in the overview they are at the lower right, beside the thin plank near the climb down to 1381; the draw that makes them cannot be identified without a run, and the picture predates the bake of 2026-12-23 and FEAT.717. Next: when runs open, take the stored camera 665.82:21.36:600.54:186.7:18.6 on current main; if the shards remain, find the node that draws them. Route and acceptance bullets were added at pickup.

## Decisions and evidence

2026-12-26, Bugfixing: the trunks are cured in code (80bad5d799, gate passed 29 s, needs a bake; at review). The pale shards are split off into a ticket of their own.

## Independent review 2026-12-26 · 80bad5d79916 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-26
- sha: 80bad5d79916
- verdict: hold
- check: test_desolation.py
- remaining: six rooms' lying trees still stand; 98461 wrong hit; the forest row is not filtered
- source: storage/topics/bugfixing-1224b/review-independent-1473.md
- holders: Opus reviewer a7dbdd863452399d2 (independent, read only)
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Independent review 2026-12-26 · a85a51136a4e · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-26
- sha: a85a51136a4e
- verdict: land
- check: test_desolation.py
- remaining: the picture of 1162 after the bake
- source: storage/topics/bugfixing-1224b/review-independent-1473b.md
- held_by: Opus reviewer a7dbdd863452399d2 (independent, read only)
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Closed by the user, 2026-12-28

> Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.

Source: chat with the session Bugfixing, on the count of landed tickets not closed. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
