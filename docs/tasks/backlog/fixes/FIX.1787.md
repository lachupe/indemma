---
id: "FIX.1787"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "webs keep off the walked line and the gem stalactite stays"}
topic_plan: "self"
fast_check: "cobweb_holds_smoke"
deep_check: "rock_held_cut_smoke"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
landed: "f236545866e1 2026-12-27"
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-26", "sha": "30b5700616ae", "verdict": "land", "check": ["cobweb_holds_smoke"], "remaining": "a dropped facing is not noted (small)", "source": "storage/topics/bugfixing-1224b/review-independent-26.md", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "landed": "f236545866e1 2026-12-27"}
user_word: {"quote": "Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.", "day": "2026-12-28", "source": "chat with the session Bugfixing, on the count of landed tickets not closed", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.1787 — A gem stalactite can vanish while the cave ceiling it hangs from stays; and the cost of holding props to the rock is unmeasured
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- A hanging gem stalactite stays while its ceiling stays.
- No web or cocoon hangs in the walked line of an open way unless the words put it there (107038, 106136).
- The main-thread cost per room of holding props to the rock is measured against 15 ms.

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

2026-12-26, left over from the review of FIX.1708 (storage/topics/bugfixing-1224b/review-independent-1708.md, eighth round): gem_stalactite (data/props/rules.json; readings.json lines 565 and 570) hangs from the roof but never gets the ceiling anchor, so it keeps the 9 m cut; whether its two rooms are cave shells is unchecked. RockHeld.hold_room must stay after MapProps.build. Measure the main-thread time per room of hold_room plus the hold() calls in dress(), first visit, over the 165 cave rooms; worst room against 15 ms.

## Decisions and evidence

2026-12-26, from FIX.1764: the web of 107038 (cobweb@east) hangs in an open way, 0.81 m from its middle at walking height, and the cocoon of 106136 (side 1, 3.79 along, 2.04 to 3.54 high) reaches into a wide way. FIX.1764's rule leaves webs out on purpose; the webs' own seat rule (cave_web_seats.gd) should keep them off the walked line unless the words put a web across the way.

## Decisions and evidence

1dee18fbcc seen in pictures by Bugfixing (109697, 112399, 14862, 107038): webs on the rock, ways clear, cocoons full size. Decided: a web with free space behind it hangs free also under an undercut (the seat rule holds, the census follows it); 1449 pieces, 14 fewer than before spread over 13 rooms, none of them filled up with half-metre webs.

## Independent review 2026-12-26 · 0ee69179be9a · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-26
- sha: 0ee69179be9a
- verdict: land
- check: cobweb_holds_smoke
- remaining: must be merged before the joint bake reaches step 8t; the count of unplaced webs is too low: 17 of the 41 bare rooms are cave shells that report none unplaced; cost of overlay.room_props() on the main thread at a cave room's entry unmeasured
- source: storage/topics/bugfixing-1224b/review-independent-1787.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Independent review 2026-12-26 · b498d8453bf2 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-26
- sha: b498d8453bf2
- verdict: land
- check: hung_ways_smoke
- remaining: must be merged before the joint bake reaches step 8t; a made-up case for hand-placed webs in cobweb_holds_smoke; the cut of the five authored heights is not reported; pictures of 9280 and 9281
- source: storage/topics/bugfixing-1224b/review-independent-1787b.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Independent review 2026-12-26 · 30b5700616ae · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-26
- sha: 30b5700616ae
- verdict: land
- check: cobweb_holds_smoke
- remaining: a dropped facing is not noted (small)
- source: storage/topics/bugfixing-1224b/review-independent-26.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Closed by the user, 2026-12-28

> Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.

Source: chat with the session Bugfixing, on the count of landed tickets not closed. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
