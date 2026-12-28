---
id: "FIX.1940"
kind: "fix"
status: "needs-verification"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"measurement": "8197 south has no side fact down"}
topic_plan: "self"
fast_check: "rule test of the cure"
deep_check: "landing gate and a picture"
implementers: ["9a7686a1-03f3-4834-8fb2-e72fd2753a33", "Bugfixing laptop"]
landed: "70cbfd784cc6 2026-12-28"
landed_work: "70cbfd784cc6"
review: {"reviewer": "fresh Opus subagent", "model": "claude-opus-5-6", "day": "2026-12-27", "sha": "dcee646f1d78", "verdict": "land", "check": ["test_side_way.py"], "remaining": "heights.json of the next bake: no side fact down on 8197 south; the picture after that bake; feature_catalogue.py's own up/down word lists (a ticket of its own)", "source": "bugfix-1226/1940-review.md", "topic": {}, "recorded_by": "a56baaac-bcaf-4ac6-850e-4e4f6c8c03c0", "landed": "70cbfd784cc6 2026-12-28"}
stage: "live"
stage_note: "Missing to close: the rest of the work: heights.json of the next bake: no side fact down on 8197 south; the picture after that bake; feature_catalogue.py's own up/down word lists (a ticket of its own); a review of what landed (16 commit(s) with changes after the judged dcee646f1d78) \u00b7 planned: measurement \u00b7 8197 south has no side fact down"
---

# FIX.1940 — 8197's reading turns a wall going up (cutting off passage south) into a cliff down
## Goal and scope

Request: split out of FIX.1890 on the lead session's word, 2026-12-26.
Outcome: 8197's south side is read as rock going up, not a cliff down.
Depends on: none
Constraints: ADR 0033 (drop rivers, not raise banks).

Fact and owner: the stored room reading (data/world/readings).

## Acceptance

- 8197's south side fact is way up, or gone, with the room's words quoted.
- heights.json of the next bake has no side fact down on 8197 south.
- Wider scope (the lead, 2026-12-27): a closed side's way follows the sides reading's up or down where it has one; words decide
  only where it has none or two that disagree; a hand line keeps its rank.
- Every side that changes is judged from the room's words; a wrong reading is corrected at its source.

## Validation

tests/test_side_way.py (red at f96f4a5163, green with the cure); landing gate; the judged table of the 63 changed sides.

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

## Found while doing FIX.1890, 2026-12-26

Room 8197, south: the stored reading (data/world/readings) has a cliff, way down, height 16, basis stated, quote 'cutting off passage to the south', from 'The flume through which the water flows here is cut deep into the mountains, cutting off passage to the south.' The words mean rock going up. It is a reading, not a word rule or a hand line. It did not make the dug ground of FIX.1939: word_cliffs skipped that side (a walk or water beyond). heights.json still carries side_facts s down and fact_words cliff for 8197. Count: 4 reading facts have 'cut deep into' or 'cut off passage' in their sentence; only this one says down.

## Note 2026-12-27

Cause (2026-12-27): not the stored reading (rr-6 says only 'blocked south cliff'); bake/side_plan/side_facts.py way_of() takes 'deep' from the sentence 'cut deep into the mountains' as down; the sides reading (sd-2) says gorge, sense up, and is not read. Census on main: 35 of 812 reading facts with an sd-2 sense disagree with the word rule. Cure awaits the lead: sd-2 sense first (about 35 sides) or only 'cutting off' as up (1 side).

## Note 2026-12-27

2026-12-27: fix/river-land-1227 @ dcee646f1d78c952640257d61538de977ce9abf3. 64 closed sides change (laptop bugfix-1226/1940-sides.md). Tests 11 files and landing gate passed; needs a bake (5, 5h, world). Review 1 HOLD at 11fbc6cc (8374 hand line still word-guessed), review 2 LAND. Not landed; no Fixes line until a bake shows 8197 south.

## Independent review 2026-12-27 · dcee646f1d78 · fresh Opus subagent

- reviewer: fresh Opus subagent
- model: claude-opus-5-6
- day: 2026-12-27
- sha: dcee646f1d78
- verdict: land
- check: test_side_way.py
- remaining: heights.json of the next bake: no side fact down on 8197 south; the picture after that bake; feature_catalogue.py's own up/down word lists (a ticket of its own)
- source: bugfix-1226/1940-review.md
- recorded_by: a56baaac-bcaf-4ac6-850e-4e4f6c8c03c0

## Checked by the lead

2026-12-27, Bugfixing laptop: diff and all 64 sides read, gate PASSED on dcee646f1d (35 passed, 0 red), review LAND, merges without conflict with main c7a5ea6b09 and with 1227b. Waits for the bake after the second one, in one branch with the wall gaps. After that bake look at 8197 S, 8085 S, 117843 N, 98748 N. Follow-up: FIX.2039.

## Checked after bake nb4 (2026-12-28)

heights.json on main 6bd69ee953: 8197 side_facts s = up 16, no fact down. Picture bugfix-1226/after-nb4-pics/s8197.png: the cliff goes up. 8085 south, 98748 north, 117843 north show no wrong rise or drop.
