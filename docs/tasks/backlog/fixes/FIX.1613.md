---
id: "FIX.1613"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"visual": "The walls of 103306 and 103307 at the clearing 101336 are elven like their neighbours'"}
worker_size: "small"
fast_check: "python tests of place.people"
deep_check: "people step and bake of the two homes' spaces"
requests: ["MAPEDIT.1444"]
implementers: ["House kit worker"]
review: {"reviewer": "fresh reviewer, 24 Dec", "day": "2026-12-24", "sha": "63065fc2d7d2", "verdict": "land", "check": ["test_folk_people.py"], "source": "storage/topics/feat-633/review-43/claude-1221/review-house-tickets-1224.md", "topic": {}, "recorded_by": "1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a"}
---

# FIX.1613 — Two homes among Rivendell's elven houses stand in dark walls of Men (103306, 103307)
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- <Each requested result and how to observe it.>
- <Compatibility requirement when relevant.>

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

## Cause

Both homes are baked with `lh` culture elven and kit mannish. data/world/people.json names them mannish by the level `site`: the rows space:fantasy-s-xanadu and space:tanmh-s-study-of-solitude of data/overlays/readings_instances.json say `culture: mannish`, with no quoted words for it (confidence 0.7). In `build_people()` (bake/inputs/folk.py) the site's reading stands before `spread`, where data/overlays/place_culture.json already says elven for both, by the room's own words ("An Elven steward stands here"). The `lh` culture asks the front room 101336, which is elven, so roof and wall disagree: the wall kit is taken from the inside room's own `wall_kit` (`legend_house()`, bake/layout_py/layout_facts.py). Way to cure: a site reading that quotes nothing for its culture must not beat a room's own words; count which other rooms that rule moves before the bake. 103306 is "Built in a blue-gray stone", so its stone stays grey. Found with MAPEDIT.1444; nothing is built.

## Independent review 2026-12-24 · 63065fc2d7d2 · fresh reviewer, 24 Dec

- reviewer: fresh reviewer, 24 Dec
- day: 2026-12-24
- sha: 63065fc2d7d2
- verdict: land
- check: test_folk_people.py
- source: storage/topics/feat-633/review-43/claude-1221/review-house-tickets-1224.md
- recorded_by: 1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a
