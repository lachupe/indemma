---
id: "FIX.1613"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
worker_size: "small"
requests: ["MAPEDIT.1444"]
verification: {"visual": "Walls of 103306 and 103307 are the elven kit; 103306 stone stays blue-gray"}
topic_plan: "docs/plan/house-kit-track.md"
fast_check: "tests/test_folk_people.py"
deep_check: "Look at 103306 and 103307 after the bake"
implementers: ["1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a", "House kit", "House kit worker"]
landed: "81054d7e6ae7 2026-12-26"
landed_work: "ca7a9dacebb3"
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.1613 — Two homes among Rivendell's elven houses stand in dark walls of Men (103306, 103307)
## Goal and scope

Request: Found with MAPEDIT.1444, 2026-12-24 (cause in the notes).
Outcome: Homes 103306 and 103307 among Rivendell's elven houses stand in elven walls, not the dark walls of Men: a site reading that quotes nothing for its culture must not beat a room's own words (bake/inputs/folk.py build_people()). 103306 is 'Built in a blue-gray stone', so its stone stays grey. Count the other rooms the rule moves before the bake.
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- The walls of 103306 and 103307 are the elven (white) kit like the rest of the elven houses; 103306's stone stays blue-gray.
- The count of other rooms moved by the rule is known before the bake and nothing else changes unintended.

## Validation

tests/test_folk_people.py (named by the review of 2026-12-24); a look at 103306 and 103307 after the bake.

Capture rooms: 103306, 103307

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

## One more room of the same kind

115199 in Rivendell also wears the kit of Men, like 103306 and 103307 (found by the Rivendell look work, FEAT.766, 24 December 2026).

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
