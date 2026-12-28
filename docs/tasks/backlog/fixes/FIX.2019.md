---
id: "FIX.2019"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "the acceptance lines hold in a test and at the named rooms"}
topic_plan: "self"
fast_check: "a test red before the cure"
deep_check: "landing gate"
landed: "9ea477bc50ca 2026-12-28"
landed_work: "d67747a9cbe6"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-28", "sha": "6bd69ee95379", "verdict": "land", "check": ["test_house_words.py"], "source": "storage/topics/bugfixing-1224b/review-independent-102.md", "landed": "9ea477bc50ca 2026-12-28", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.2019 — A ruined log house is built of stone inside with a whole plank ceiling, because its walls and roof are described only in the rooms outside (17292)
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- The inside of 17292 has log walls and a caved-in roof, as the words outside say.
- Insides that disagree with their outside room's words are counted over the map.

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

Seen by Bugfixing on 2026-12-27 in main c7a5ea6b09 (storage/topics/bugfixing-1224b/seen-main-c7a5/t1893-17292-0.png); no words of the user. Inside the Anduin Lighthouse Tavern 17292 the walls are mossy broken stone and the ceiling is whole. The words outside its front: 'A rickety old large wooden house ... The walls, made up of fat logs, are covered in thick moss and lichens ... The roof ... most of it caved in long ago - and only the broadest balks stay at their place.' Its own words: 'tumbled beams and broken planks'. Wanted: a house's inside takes wall material and roof state from the words of its own house, also when only the outside room says them. Count over the map how many insides disagree with what their outside room says of the same house, before any rule. Related: FIX.1947, FIX.1956, FIX.2011 (roof state from a room's own words).

## Count and rule

About 20 insides are drawn in another material than their outside words say (12 outside wood, inside stone), 4 with a roof broken only outside. Rule: own words win and are cured first; else a read row with the outside room's exact quote. Roof states wait for FIX.1956. List: storage/topics/bugfixing-1224b/2019-findings.md.

## Independent review 2026-12-27 · 471d171df6a6 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-27
- sha: 471d171df6a6
- verdict: hold
- check: test_readings_materials.py
- remaining: walls: cure 2247, 17798-17799, 110143/2217 and 3768; roofs: the mill's row belongs to 117346, and FIX.1956 first; after the bake compare the outer faces of 2175, 4646, 11229, 12077
- source: storage/topics/bugfixing-1224b/review-independent-78.md
- holders: Opus reviewer a7dbdd863452399d2 (independent, read only)
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Independent review 2026-12-27 · a89b3f9525d1 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-27
- sha: a89b3f9525d1
- verdict: land
- check: test_readings_materials.py
- remaining: the roofs (fix/2019-house-roof-words-1227b @ 1cf68469e0) after FIX.1956; after the bake compare the outer faces of 2175, 4646, 11229, 12077 and look at 17292, 116897, 9757
- source: storage/topics/bugfixing-1224b/review-independent-80.md
- held_by: Opus reviewer a7dbdd863452399d2 (independent, read only)
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Decisions and evidence

Walls merged into fix/bugfixing-joint-1227t @ 4107db20d0a7e13cbda424d542186c5959bfd104 (review 80). Left over: 119747 (its quote names timber and tight stonework, stays timber) and 9715 (timber read from the waterwheel, the room is stone). Roofs wait for the user's look at FIX.1956.

## Independent review 2026-12-27 · 1cf68469e06c · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-27
- sha: 1cf68469e06c
- verdict: land
- check: roofless_ceiling_smoke
- remaining: after the bake: 17292, 17933, 2705, 117346 show their gaps; 116897, 9757 walls; outer faces of 2175, 4646, 11229, 12077 unchanged at hidden ways
- source: storage/topics/bugfixing-1224b/review-independent-81.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Decisions and evidence

- 2026-12-28, pictures of main 6bd69ee953 (baked), looked at by the Bugfixing main session: holds at 17292 (log walls, caved-in roof with sky), 116897 and 9757; 117346 has its gap in the ceiling, dark because a storey is above (storage/rented/results/probe-look-nb4-1228-1228-075758-3343818/pics/2019_*.png). Not looked at: 17933, 2705, the outer faces.

## Independent review 2026-12-28 · 6bd69ee95379 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-28
- sha: 6bd69ee95379
- verdict: land
- check: test_house_words.py
- remaining: pictures of 17933, 2705 and the outer faces of 2175 4646 11229 12077
- source: storage/topics/bugfixing-1224b/review-independent-102.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Decisions and evidence

- 2026-12-28, pictures of main deb2541994, looked at by the Bugfixing main session: holds at 17933 and 2705 (gaps in the ceiling); the outsides of 2175, 4646, 11229 and 12077 show nothing at their hidden ways (storage/rented/results/probe-look-nb4c-1228-1228-095540-670942/pics/2019_*.png).

## Independent review 2026-12-28 · 6bd69ee95379 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-28
- sha: 6bd69ee95379
- verdict: land
- check: test_house_words.py
- source: storage/topics/bugfixing-1224b/review-independent-102.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737
