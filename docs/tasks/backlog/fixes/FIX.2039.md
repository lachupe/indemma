---
id: "FIX.2039"
kind: "fix"
status: "needs-verification"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"measurement": "whole-map list before and after, gains and losses named"}
topic_plan: "self"
fast_check: "rule test of the cure"
deep_check: "landing gate"
implementers: ["9a7686a1-03f3-4834-8fb2-e72fd2753a33", "Bugfixing laptop", "claude-sonnet-5-6 session"]
landed: "70cbfd784cc6 2026-12-28"
landed_work: "70cbfd784cc6"
review: {"reviewer": "claude-opus subagent", "model": "claude-opus", "day": "2026-12-27", "sha": "0c31dec11ad2", "verdict": "land", "check": ["test_feature_way.py", "test_land_features.py"], "remaining": "101673 north, 5521 west, 14150 west and 117822 north; terrain_facts.py and landform_facts.py keep their own word lists", "source": "fresh subagent review a28d96fe1749b8276, 2026-12-27", "topic": {}, "recorded_by": "a56baaac-bcaf-4ac6-850e-4e4f6c8c03c0", "landed": "70cbfd784cc6 2026-12-28"}
stage: "live"
stage_note: "Missing to close: the rest of the work: 101673 north, 5521 west, 14150 west and 117822 north; terrain_facts.py and landform_facts.py keep their own word lists; a review of what landed (3 commit(s) with changes after the judged 0c31dec11ad2) \u00b7 planned: measurement \u00b7 whole-map list before and after, gains and losses named"
---

# FIX.2039 — The feature catalogue guesses up or down from its own word lists: at least 39 walls go against the sides reading
## Goal and scope

Request: found while fixing FIX.1940, 2026-12-27; filed by Bugfixing laptop.
Outcome: the stored sides reading decides whether a wall or cliff goes up or down; words decide only where it says nothing, by the same function as FIX.1940.
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- The feature catalogue and FIX.1940's side facts ask one function; the catalogue's own word lists for up and down are gone or used only where the reading is silent.
- Every side that changes is listed over the whole map and judged from the room's words; 118277 east and 16413 south first.
- A rule test is red before and green after.
- Rooms the cause does not touch stay as they are.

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

## Found while doing FIX.1940

2026-12-27, session water-course. tools/feature_catalogue.py (SAYS_DOWN, SAYS_UP, STRONG_DOWN, way_in()) decides up or down for cliffs and walls by words, as bake/side_plan/side_facts.py did until FIX.1940 (fix/river-land-1227 @ dcee646f1d, side_facts.sense_of()). At least 39 of its walls go the other way from the stored sides reading; look first at 118277 east and 16413 south. Its results are read by bake/planes/land_features.py and bake/inputs/room_reading.py. Wanted: the sides reading decides, words only where it says nothing, from the same function as FIX.1940; every changed side judged from the room's words. Start after FIX.1940 has landed.

## Independent review 2026-12-27 · 1e0231423ee1 · claude-opus subagent

- reviewer: claude-opus subagent
- model: claude-opus
- day: 2026-12-27
- sha: 1e0231423ee1
- verdict: land
- check: test_feature_way.py
- remaining: 101673 north and 5521 west still read wrong by the word rule (no sides sense); drop_said() looks only at compass words before the phrase; terrain_facts.py and landform_facts.py keep their own word lists
- source: fresh subagent review a8b61107a2459c979, HOLD at 9c2b25732d then LAND at 1e0231423e, 2026-12-27
- recorded_by: a56baaac-bcaf-4ac6-850e-4e4f6c8c03c0

## Note 2026-12-27

fix/side-heights-1227 @ 1e0231423e: tests and landing gate passed on the rented machine, review LAND. Not landed. Still wrong: 101673 north, 5521 west. A rebuild of the stale features.json.gz also loses 18827 w, 116953 n s, 109365 e, 120807 e. Findings: storage/bugfix-1226/2039-findings.md

## Note 2026-12-27

fix/side-heights-1227 @ 0c31dec11a: review LAND. Open: 101673 north, 5521 west, 14150 west (far valley, nothing drawn), 117822 north drawn down as on 1227h. Not landed.

## Independent review 2026-12-27 · 0c31dec11ad2 · claude-opus subagent

- reviewer: claude-opus subagent
- model: claude-opus
- day: 2026-12-27
- sha: 0c31dec11ad2
- verdict: land
- check: test_feature_way.py, test_land_features.py
- remaining: 101673 north, 5521 west, 14150 west and 117822 north; terrain_facts.py and landform_facts.py keep their own word lists
- source: fresh subagent review a28d96fe1749b8276, 2026-12-27
- recorded_by: a56baaac-bcaf-4ac6-850e-4e4f6c8c03c0

## Checked after bake nb4 (2026-12-28)

Pictures e118277 and s16413 in bugfix-1226/after-nb4-pics: the ground rises east and south as the words say. 101673 north and 5521 west stay named as read by the word rule.
