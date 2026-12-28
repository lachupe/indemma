---
id: "FIX.1786"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"visual": "109697 from the map view"}
topic_plan: "self"
fast_check: "rock_held_cut_smoke"
deep_check: "wall_fade_cone_smoke"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
landed: "b8fd75938dfc 2026-12-27"
landed_work: "8d8984495c88"
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-26", "sha": "0ee69179be9a", "verdict": "land", "check": ["rock_held_cut_smoke"], "remaining": "must be merged before the joint bake reaches step 8t (it wakes 8t); a look after the landing", "source": "storage/topics/bugfixing-1224b/review-independent-1787.md", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "landed": "b8fd75938dfc 2026-12-27"}
user_word: {"quote": "Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.", "day": "2026-12-28", "source": "chat with the session Bugfixing, on the count of landed tickets not closed", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.1786 — A thin pale strip of cave rock hangs across the opened room 109697
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- No strip of cave rock hangs across the opened room at 109697 in the map view; counted over the shell rooms.

Capture rooms: 109697, 111849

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

2026-12-26, from FIX.1708: a sliver of the cave shell (proven by tinting its shader), left when the camera cuts the rock away; it crosses the figure. Same before and after FIX.1708. Picture /home/aza/mume/storage/rented/results/fix-1708c-cut-with-the-rock-1226-1226-053429-2407030/pics/low_109697_225.png. 111849 at 228 has a small pale upright sliver on the far wall, not identified.

## Independent review 2026-12-26 · 03c6a84306ad · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-26
- sha: 03c6a84306ad
- verdict: land
- check: rock_held_cut_smoke
- remaining: top_of() resets cut_near_only
- source: storage/topics/bugfixing-1224b/review-independent-1786.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Independent review 2026-12-26 · 0ee69179be9a · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-26
- sha: 0ee69179be9a
- verdict: land
- check: rock_held_cut_smoke
- remaining: must be merged before the joint bake reaches step 8t (it wakes 8t); a look after the landing
- source: storage/topics/bugfixing-1224b/review-independent-1787.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Closed by the user, 2026-12-28

> Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.

Source: chat with the session Bugfixing, on the count of landed tickets not closed. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
