---
id: "FIX.2031"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Bugfixing"
verification: {"scenario": "buildings_smoke green or each line named"}
topic_plan: "self"
fast_check: "a test red before the cure"
deep_check: "landing gate"
stage: "in-progress"
branch: "fix/2031-lid-checks-1230"
worktree: "mume3d-bf-2031"
assignment: {"session": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-2031", "branch": "fix/2031-lid-checks-1230", "started": "2026-12-30T10:12:18Z"}
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-30", "sha": "699039ba5aab", "verdict": "land", "check": ["buildings_smoke"], "source": "storage/topics/bugfixing-1224b/review-independent-185.md", "held_by": ["Opus reviewer a7dbdd863452399d2 (independent, read only)"], "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
---

# FIX.2031 — buildings_smoke is red on main: parts of rooms reach into the roof of the building they stand in (tree house 107263 and others, 38 lines)
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- buildings_smoke is green: no part of a room reaches into the roof of the building it stands in; counted over the map before and after.
- The test is not loosened.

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

## Finding

The same 38 lines on main (storage/rented/results/main-1226-142426-2457745) and on a774a1a1a7. First: which are real (trunk 7.21, door leaf 3.01, a signpost of 107264 inside the lid of 107263) and which only mean that a tree house's trunk goes through its roof by design. Then the rule.

## First reading

Part of the 38 lines is the test's: it surveys the raw map, not the baked one the game draws. On the baked map 190 lines come, mostly props in houses with a small baked size; not known yet whether the player sees them.

## Decisions and evidence

The survey in buildings_smoke measured things in small rooms at full size; it now scales them as the window does (review 79, merged into fix/bugfixing-joint-1227t). 33 lines are left, listed in storage/topics/bugfixing-1224b/2031-findings.md; pictures and causes are next, the ticket stays open.

## Decisions and evidence

28 Dec: the rule 'a line counts only when a triangle of the piece is inside the lid' was built and measured (fix/2031-parts-under-roof-1227 @ 1ce61bdeca, test only, still red): it removes none of the 33 lines, so the guess that the box measure alone caused them is refuted. Open: whether the roof or ceiling hides those triangles, the four citadel lines, the four guard keep street lines, the slot at 123231. The lines of 2480 and 17722 belong to FIX.2084. Released to the free list.

## Independent review 2026-12-30 · 6e3bd00c4fa6 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-30
- sha: 6e3bd00c4fa6
- verdict: hold
- check: buildings_smoke
- source: storage/topics/bugfixing-1224b/review-independent-174.md
- holders: Opus reviewer a7dbdd863452399d2 (independent, read only)
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Independent review 2026-12-30 · de24401b010c · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-30
- sha: de24401b010c
- verdict: hold
- check: buildings_smoke
- source: storage/topics/bugfixing-1224b/review-independent-184.md
- holders: Opus reviewer a7dbdd863452399d2 (independent, read only)
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Independent review 2026-12-30 · 699039ba5aab · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-30
- sha: 699039ba5aab
- verdict: land
- check: buildings_smoke
- source: storage/topics/bugfixing-1224b/review-independent-185.md
- held_by: Opus reviewer a7dbdd863452399d2 (independent, read only)
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Decisions and evidence

30 Dec, reviews 184 and 185: the checks are strict again and 21 lines are left (33 before): 10 belong to FIX.2084 (2474 into 2480 and 17722), 8 need a bake (citadel 102835 102838 102843 102850, streets 102796 102806 102816 102823), 1 lists towers whose walls are wider than their rooms (1494 4975 101422 117249, cause not proven), 1 is a rock face through a ceiling at 13226, 1 is the slot check's own fault (113316 takes a rope rail for a wall). Rails of flights now take the room's scale: 5 rooms with wood (982 117057 118093 120176 120177), 1 carved (123230). Left as they are: the cheek tracery of 101440 and 105221 is 1.02 high in rooms of half and 0.7 scale, on cheek stones that take no scale either; and leaf_post's neck and tip offsets take no scale.

## Decisions and evidence

30 Dec: the rails and the stricter checks are on main (9bd4964454). The ticket stays open for the 21 lines listed above.
