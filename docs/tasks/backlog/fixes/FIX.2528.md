---
id: "FIX.2528"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
---

# FIX.2528 — Metal doors of a plated leaf glow almost white in lamplight (4975 north, 13337 west)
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

## Found 2027-01-02

Pictures of the baked world: 4975 north (silver) is the brightest thing in a dim room and reads as white planks; 13337 west (bronze) is pale peach; 9220 east (iron) cream; 7809 north (iron, 'rusty, sunk into the kiln like an oven door') a clean light grey. The model is right, its tones are too light: METAL_TONES in src/runtime/rooms/way_looks/way_looks.gd. Runtime only, no bake. Pass: in these four rooms the door is darker than or as dark as the wall round it and reads as its metal. Pictures: storage/tmp/after-bake-0101/more2/door2-*.png
