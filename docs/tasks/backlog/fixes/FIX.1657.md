---
id: "FIX.1657"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "Layout and plots give one answer to whether a room is a building"}
topic_plan: "self"
fast_check: "a rule test on a made-up roofed legend home"
deep_check: "whole-map count of differences is 0; 110127 after the bake"
---

# FIX.1657 — The edge table plans a house on a room the layout counts as no building (110127)
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- One owner says whether a room is a building; the layout and the plots both ask it, and the other rule is deleted.
- Over the whole map the two never differ.
- 110127 is drawn as a stone hall, not as a cave.

## Validation

- A rule test on a made-up roofed legend home with an underground sky reading; the whole-map count; 110127 after the bake.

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

## Found after nb1233's bake, 24 December 2026

Request: found by House kit. Arvegil's Stone Hall 110127 (legend home on Arnor Lane, Fornost) has look_sky underground (readings_skies.json), so world.encloses() says it is no building and the layout makes no building key; bake/edges/plots.py still plans a house for it, since legend homes are always taken as roofed. The game now takes the plan as the building (register_planned_home, fix/nb1233-house-reds-1224). Outcome: one owner says whether a room is a building, for the layout and the plots alike, and the hall inside is drawn as a stone hall, not a cave. Needs a bake from the room facts on.
