---
id: "FIX.1790"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"visual": "118520 south shows its flame"}
topic_plan: "self"
fast_check: "props_smoke"
deep_check: "hung_ways_smoke"
landed: "e125720fada7 2026-12-27"
landed_work: "8d8984495c88"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-28", "sha": "57462a6cf268", "verdict": "land", "check": ["hung_rock_smoke"], "source": "storage/topics/bugfixing-1224b/review-independent-105.md", "landed": "e125720fada7 2026-12-27", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.1790 — Hung torches sit on the room's flat wall plane, so the drawn cave rock can cover the flame: 118520 south
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- No hung light of a cave room has its flame or head behind the drawn rock, counted over all shell rooms.
- No hung piece floats off the rock.

Capture rooms: 118520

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

2026-12-26, proven in FIX.1784 (storage/topics/bugfixing-1224b/1784-findings.md): a ray from the game camera hits the cave shell's inside at 2.707 m, the flame is at 2.745 m; with the depth test off the flame shows on its head. MapProps.seat returns early for WALL/HANG. How many torches are covered is not counted.

## Independent review 2026-12-26 · ac0171938617 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-26
- sha: ac0171938617
- verdict: land
- check: hung_rock_smoke
- remaining: landing with the branch; limit of the kept rock; hidden sides in a picture
- source: storage/topics/bugfixing-1224b/review-independent-1784.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Independent review 2026-12-26 · 598ca39fed7a · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-26
- sha: 598ca39fed7a
- verdict: land
- check: hung_rock_smoke
- remaining: nothing
- source: storage/topics/bugfixing-1224b/review-independent-1784.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Independent review 2026-12-26 · ff462a65b175 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-26
- sha: ff462a65b175
- verdict: land
- check: props_smoke, hung_ways_smoke
- remaining: a picture of 118520 south after the bake
- source: storage/topics/bugfixing-1224b/review-independent-1784.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Independent review 2026-12-27 · e125720fad · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-27
- sha: e125720fad
- verdict: land
- check: hung_rock_smoke
- remaining: picture of 118520 south
- source: storage/topics/bugfixing-1224b/review-independent-66.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Pictures on main 27 Dec

118520 south: the light falls on the rock, but no torch and no flame can be seen. Look again after the second bake; if still so, not cured. (main 049c22b380, storage/topics/bugfixing-1224b/seen-close-doubt.png; seen by the session Bugfixing.)

## Decisions and evidence

- 2026-12-28, pictures of main deb2541994, looked at by the Bugfixing main session: holds. 118520: the torch's flame stands free before the rock (storage/rented/results/probe-look-nb4c-1228-1228-095540-670942/pics/1790_118520.png).

## Independent review 2026-12-28 · 57462a6cf268 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-28
- sha: 57462a6cf268
- verdict: land
- check: hung_rock_smoke
- source: storage/topics/bugfixing-1224b/review-independent-105.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737
