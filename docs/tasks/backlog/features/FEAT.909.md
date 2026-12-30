---
id: "FEAT.909"
kind: "feature"
status: "needs-verification"
priority: "P1"
area: "feature"
renamed_from: []
owner: "unassigned"
track: "Hardening"
verification: {"scenario": "Room with people, chest, board and loot: at rest, hover, Alt held: circles only for target and selection; outlines and words on hover or after 0.3 s of Alt"}
topic_plan: "self"
fast_check: "thing_outline_smoke"
deep_check: "tools/quick_gate.sh --landing"
implementers: ["46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "Hardening", "hardening-swarm"]
landed: "65f49ca8095b 2026-12-30"
review: {"reviewer": "independent reviewer (sonnet)", "day": "2026-12-30", "sha": "302e25347fb9", "verdict": "land", "check": ["thing_outline_smoke"], "remaining": "corpses seen from above still look pale (the rim, not the fill); not seen in daylight; no test pins the fill's strength, the pictures are the proof", "source": "storage/tmp/hardening/review-alt-fill-1230.md", "topic": {}, "recorded_by": "46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "landed": "65f49ca8095b 2026-12-30"}
stage: "live"
stage_note: "Missing to close: the rest of the work: corpses seen from above still look pale (the rim, not the fill); not seen in daylight; no test pins the fill's strength, the pictures are the proof; a review of what landed (it judged 302e25347fb9, the work is 65f49ca8095b) \u00b7 planned: scenario \u00b7 Room with people, chest, board and loot: at rest, hover, Alt held: circles only for target and selection; outlines and words on hover or after 0.3 s of Alt"
---

# FEAT.909 — Ground circles only for selection and target; holding Alt outlines everything usable
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- Room with people, chest, board and loot: at rest, hover, Alt held: circles only for target and selection; outlines and words on hover or after 0.3 s of Alt.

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

## Note 2026-12-30

The user, 2026-12-30: "Also the texts, do not show them per default, show when alt is pressed of hovered over. Same logic, i think. We can later thing of highlighting legend loot". Read as: labels over things (loot, corpses, containers, boards and so on) follow the silhouette; nameplates of people and mobs stay.

## Note 2026-12-30

The user, 2026-12-30, on the silhouettes and labels part: "Let fable review it. also from the performance perspective". And: "This alt and circles change is something I would like to see in it" (this landing).

## Note 2026-12-30

Fable review of f2ccf3f8c2 (2026-12-30): HOLD for missing proof, no logic defect found. Asked for: more test cases, warm-up proof, repaint only on real changes, measurements with Alt held. Full text: storage/tmp/hardening/review-909-fable.md.

## Note 2026-12-30

The user, 2026-12-30: "The highlight should appear after a brief delay, i guess. Like 300ms or 400ms". Set to 300 ms after Alt goes down, so Alt+W and the like do not flash; hover stays instant.

## Independent review 2026-12-30 · d33643a72fdc · fable

- reviewer: fable
- day: 2026-12-30
- sha: d33643a72fdc
- verdict: land
- check: thing_outline_smoke
- remaining: a look at pictures from the game
- source: storage/tmp/hardening/review-909-fable.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40

## Note 2026-12-30

Pictures from the game judged by Hardening on main 4c59e68677 (test room, dark): at rest only circles on self, group and target; Alt lights door, chests, corpses, loot, board and fountain from above, in third and in first person; the pointer lights the board and the loot. Alt shows after 445 to 524 ms, gpu +0.12 ms, frame time unchanged. Fault: the fill of 0.18 turned chests and corpses nearly white in the dark; 0.05 on fix/alt-fill-1230. Compared in storage/tmp/hardening/alt-fill-compare-above.png and -first.png.

## Independent review 2026-12-30 · 302e25347fb9 · independent reviewer (sonnet)

- reviewer: independent reviewer (sonnet)
- day: 2026-12-30
- sha: 302e25347fb9
- verdict: land
- check: thing_outline_smoke
- remaining: corpses seen from above still look pale (the rim, not the fill); not seen in daylight; no test pins the fill's strength, the pictures are the proof
- source: storage/tmp/hardening/review-alt-fill-1230.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40
