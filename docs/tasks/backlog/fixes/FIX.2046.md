---
id: "FIX.2046"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "the acceptance lines hold in pictures of the named rooms"}
topic_plan: "self"
fast_check: "a test red before the cure"
deep_check: "landing gate"
landed: "d67747a9cbe6 2026-12-28"
landed_work: "d67747a9cbe6"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-28", "sha": "6bd69ee95379", "verdict": "land", "check": ["fall_rule_smoke"], "remaining": "a lit picture of 109137; a run that shows find_enclosed's result unchanged over the map", "source": "storage/topics/bugfixing-1224b/review-independent-102.md", "landed": "d67747a9cbe6 2026-12-28", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
user_word: {"quote": "Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.", "day": "2026-12-28", "source": "chat with the session Bugfixing, on the count of landed tickets not closed", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.2046 — House of Mirdain 13343: from inside the floor and the ceiling of the room are black
## Goal and scope

Request: seen while closing FIX.1751. Picture: storage/topics/bugfixing-1224b/seen-close-doubt.png, bottom left (main 049c22b380, looking north): black below and above, the next hall is drawn behind.

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- 13343 shows its floor and its ceiling, or the opening its words name.
- The cause is named and like rooms are counted over the map.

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

Cause: MapCatalogue.drawn() and placed() leave out every DEATHTRAP room (70), and docs/current/map-layout.md says so too. That contradicts ADR 0492 (the user, 2026-11-22 and 11-25): only a death trap that is also a fall is not drawn; any other death trap is drawn as its words say. 13343 (Captured Geyser) is a geyser that throws you up, not a fall, so it has to be drawn. To do: count the 70 by fall / not fall, then drawn() and placed() leave out only the falls, and the doc line follows the ADR.

## Decisions and evidence

Decided within ADR 0492 (Bugfixing, 27 Dec): 70 death traps, 43 falls today. Falls by their words although classed as water: 7136, 8468, 119698, 60234; they stay undrawn. A death trap with no name and no words stays undrawn, there is nothing to draw it by. The rest are drawn as their words say; client and bake land together.

## Independent review 2026-12-27 · 69372faabcd8 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-27
- sha: 69372faabcd8
- verdict: hold
- check: death_post_smoke
- remaining: the found run's GDScript twins, RULES_CODE with rules_hash_smoke, ground-and-ways.md:264; after the bake test_open_land_cave_kits green and pictures of 13343, 109137, 112322
- source: storage/topics/bugfixing-1224b/review-independent-82.md
- holders: Opus reviewer a7dbdd863452399d2 (independent, read only)
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Independent review 2026-12-27 · 50ced57ad742 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-27
- sha: 50ced57ad742
- verdict: land
- check: rules_hash_smoke
- remaining: bake; pictures 13343, 109137, 112322; whether the found result changes (then RULES_VERSION up)
- source: storage/topics/bugfixing-1224b/review-independent-83.md
- held_by: Opus reviewer a7dbdd863452399d2 (independent, read only)
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Decisions and evidence

- 2026-12-28, pictures of main 6bd69ee953 (baked), looked at by the Bugfixing main session: holds at 13343 (floor and ceiling drawn) and 112322; 109137 is too dark to judge at hour 13 from the eyes view (storage/rented/results/probe-look-nb4-1228-1228-075758-3343818/pics/2046_*.png).

## Independent review 2026-12-28 · 6bd69ee95379 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-28
- sha: 6bd69ee95379
- verdict: land
- check: fall_rule_smoke
- remaining: a lit picture of 109137; a run that shows find_enclosed's result unchanged over the map
- source: storage/topics/bugfixing-1224b/review-independent-102.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Decisions and evidence

- 2026-12-28, pictures of main deb2541994, looked at by the Bugfixing main session: 109137 is a platform in a tree and shows its boards (storage/rented/results/probe-look-nb4c-1228-1228-095540-670942/pics/2046_109137.png).

## Closed by the user, 2026-12-28

> Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.

Source: chat with the session Bugfixing, on the count of landed tickets not closed. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
