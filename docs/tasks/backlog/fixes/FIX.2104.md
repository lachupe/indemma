---
id: "FIX.2104"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "117690 shows its house in a picture; small_town_smoke green"}
topic_plan: "self"
fast_check: "tests/small_town_smoke.gd"
deep_check: "landing gate"
landed: "d454f149ad87 2026-12-28"
landed_work: "dd3de279441b"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-28", "sha": "84c8b2fff77f", "verdict": "land", "check": ["small_town_smoke"], "source": "storage/topics/bugfixing-1224b/review-independent-103.md", "landed": "d454f149ad87 2026-12-28", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.2104 — Bree: A Small House 117690 draws no house, the cave shell takes it (masonry drawer "shell" after the found refresh)
## Goal and scope

Request: found with the second bake: 117690, A Small House in Bree, draws no house, because the found refresh calls its masonry shell.
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- 117690 is built as a house and its house stands; no other room of the refresh changed from built to shell without its words (list).
- tests/small_town_smoke.gd is back in tier map without the parked comment and green after the bake.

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

## Cause, found in the nb3-1227 gate

found.json refresh 132cb7c1f0 gives mume:12574319 (room 117690, A Small House, Bree, wall_kit finish_green_board) a masonry drawer "shell". The cave shell then draws the room and FIX.1887 gives it no house record, so no house stands there. tests/small_town_smoke.gd answers "refused 117690"; it is parked (user 2026-12-27: "GO without it, we need bake to land asap"). Fix in the next bake: the found/masonry reading must say built (wakes layout and cave shell); then set the smoke back to tier map and drop the parked comment.

## Independent review 2026-12-27 · f1e428f85dc0 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-27
- sha: f1e428f85dc0
- verdict: land
- check: masonry_rule_smoke
- remaining: After the found refresh and bake: mume:12574319 gone from facts.masonry, small_town_smoke green, a picture of 117690.
- source: storage/topics/bugfixing-1224b/review-independent-85.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Decisions and evidence

27 Dec: in fix/bugfixing-joint-1227v @ dd3de27944 for tonight's bake, by way of the laptop's joint branch. Landing gate there: one red, small_town_smoke (117690), expected until the found refresh and the bake.

## After the nb4 bake (2026-12-28)

On 3f25bb5136 (main 6bd69ee953 + cave exits) small_town_smoke: plot houses 123, refused 0, so 117690 is built again. The test then reports SKIPPED 'the bake at hand draws no settlement', as in every run seen since 12-27: town_rules, late_arrival and quit_unfinished never run on the real map. Still missing: the picture of 117690.

## Decisions and evidence

- 2026-12-28, pictures of main 6bd69ee953 (baked), looked at by the Bugfixing main session: holds. 117690 stands as a house again (storage/rented/results/probe-look-nb4-1228-1228-075758-3343818/pics/2104_117690.png); the laptop's bugfix session reports small_town_smoke with 123 plot houses, 0 refused.

## Independent review 2026-12-28 · d454f149ad87 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-28
- sha: d454f149ad87
- verdict: land
- check: masonry_rule_smoke
- source: storage/topics/bugfixing-1224b/review-independent-85.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Independent review 2026-12-28 · 84c8b2fff77f · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-28
- sha: 84c8b2fff77f
- verdict: land
- check: small_town_smoke
- remaining: small_town_smoke green on the baked main 6bd69ee953 (running)
- source: storage/topics/bugfixing-1224b/review-independent-103.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Independent review 2026-12-28 · 84c8b2fff77f · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-28
- sha: 84c8b2fff77f
- verdict: land
- check: small_town_smoke
- source: storage/topics/bugfixing-1224b/review-independent-103.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Decisions and evidence

- 2026-12-28 on baked main 6bd69ee953: small_town_smoke, every_plot_stands ran: 123 plot houses, 0 refused (storage/rented/results/probe-look-nb4-1228-1228-094326-490157). The run counts as skipped only for its settlement half (FIX.2149).
