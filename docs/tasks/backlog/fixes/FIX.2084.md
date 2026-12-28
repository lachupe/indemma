---
id: "FIX.2084"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "the acceptance lines hold in pictures of 2482"}
topic_plan: "self"
fast_check: "a test red before the cure"
deep_check: "landing gate"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
landed: "1f62bf01ac0c 2026-12-28"
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-28", "sha": "1b3a1ecfb6bd", "verdict": "land", "check": ["room_skirt_runs_smoke"], "source": "storage/topics/bugfixing-1224b/review-independent-111.md", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "landed": "1f62bf01ac0c 2026-12-28"}
user_word: {"quote": "Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.", "day": "2026-12-28", "source": "the user in the Bugfixing session, on tickets landed on main but not closed", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.2084 — Green Dragon 2482: the unfound hidden way east shows as a gap with open sky, and sky shows in a slit all along under the ceiling
## Goal and scope

Request: seen on main 049c22b380 while checking FIX.2036, picture storage/rented/results/main-1227-132516-168933/c19.png (discovery on, unfound).
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- With discovery on, 2482's east wall is whole timber wall up to the ceiling; nothing tells where the way is.
- No sky shows between the walls and the ceiling of the room.
- Rooms with the same fault (a side whose cover or wall is lower than the ceiling over it) are counted over the map; one rule cures them.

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

Cause: covers and door pieces stand on the lower ground of the line, the ceiling on the room's floor; the skirt under the ceiling is switched off by one tall piece. 158 sides in 70 rooms show a slit, 194 covers are lower than their ceiling. Rule (game side, no bake): a roofed side is closed to the ceiling from its lowest top; an unfound way's cover is the closed wall over the whole door piece. FIX.2083's cover is built with it.

## Decisions and evidence

28 Dec, pictures judged at 41f1d298a5: 2482 unfound is a whole wall, the holes over doors are closed (11905, 2482 found): accepted as the first half. Still open: thin slivers of sky over the panel tops beside the door of found 2482 (the second acceptance line), so the first half lands with Root, not Fixes. 8033 has no pictures: FIX.2145.

## Independent review 2026-12-28 · e12a4c440693 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-28
- sha: e12a4c440693
- verdict: hold
- check: room_skirt_runs_smoke
- remaining: The runs kept in the building cache depend on what is found: a door found in play shows open sky again. Then the slivers over the panels.
- source: storage/topics/bugfixing-1224b/review-independent-97.md
- holders: Opus reviewer a7dbdd863452399d2 (independent, read only)
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Independent review 2026-12-28 · 7d0363f35028 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-28
- sha: 7d0363f35028
- verdict: land
- check: room_skirt_runs_smoke
- remaining: thin slivers of sky over some neighbouring wall panels (2482 east found), as before
- source: storage/topics/bugfixing-1224b/review-independent-103.md
- held_by: Opus reviewer a7dbdd863452399d2 (independent, read only)
- answers: the kept room facts hold both forms (751c6cab81), red test for a find in play
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Independent review 2026-12-28 · 1b3a1ecfb6bd · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-28
- sha: 1b3a1ecfb6bd
- verdict: land
- check: room_skirt_runs_smoke
- source: storage/topics/bugfixing-1224b/review-independent-111.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Decisions and evidence

28 Dec, closing pictures on storage/topics/bugfixing-1224b/seen-nb5-closing.png (main 1b3a1ecfb6), judged by the bug fixing session: 2482 east unfound is whole timber wall, nothing tells of the way; 2482 north whole. Found, small slivers of daylight show along the top of the east wall over the panels beside the door. The slivers go to their own ticket; this one closes with the next batch's trailer.

## Closed by the user, 2026-12-28

> Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.

Source: the user in the Bugfixing session, on tickets landed on main but not closed. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
