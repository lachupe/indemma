---
id: "FIX.2025"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "the acceptance lines hold in the named smoke"}
topic_plan: "self"
fast_check: "the named smoke, red today"
deep_check: "landing gate"
landed: "17d5734e884a 2026-12-28"
landed_work: "d67747a9cbe6"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-28", "sha": "57462a6cf268", "verdict": "land", "check": ["vertical_entrance_smoke", "map_smoke"], "source": "storage/topics/bugfixing-1224b/review-independent-105.md", "landed": "17d5734e884a 2026-12-28", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.2025 — map_smoke is red on main: three places entered by a way up or down have no stair head or shaft (Durbuk-hai refuge, escape-passage-2, nether-route)
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- map_smoke is green: every place entered by a way up or down has its stair head or shaft; counted over the map.
- No unfound hidden way shows.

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

Measured on main c7a5ea6b09 on 2026-12-27: storage/rented/results/probe-main-1747-compare-1227-1227-082841-2036792. Find when it began and cure the rule, not the named rooms.

## Cause and rule

place_vertical (bake/layout_py/storeys.py and its GDScript twin) drops an entrance room's offset from the middle of its cell when the way is not seated, so the stairwell misses its room: 3 of 395 spaces. Rule: the stairwell meets the entrance room's own middle; the way's spot is added only when seated. Needs a bake.

## Independent review 2026-12-27 · 17d5734e884a · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-27
- sha: 17d5734e884a
- verdict: land
- check: vertical_entrance_smoke
- remaining: after the bake: map_smoke; look at 7642-7880, 111823-111830, 112145-112146
- source: storage/topics/bugfixing-1224b/review-independent-79.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Decisions and evidence

- 2026-12-28 on baked main 6bd69ee953: map_smoke green (storage/rented/results/probe-look-nb4-1228-1228-094326-490157).

## Decisions and evidence

- 2026-12-28, pictures of main deb2541994, looked at by the Bugfixing main session: holds. 7642, 7880, 111823, 111830, 112145, 112146 have their hatch, ladder or opening (storage/rented/results/probe-look-nb4c-1228-1228-095540-670942/pics/2025_*.png); map_smoke green.

## Independent review 2026-12-28 · 57462a6cf268 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-28
- sha: 57462a6cf268
- verdict: land
- check: vertical_entrance_smoke, map_smoke
- source: storage/topics/bugfixing-1224b/review-independent-105.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737
