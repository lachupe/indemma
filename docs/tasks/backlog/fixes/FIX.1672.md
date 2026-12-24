---
id: "FIX.1672"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
---

# FIX.1672 — Rivendell 105212: a black timber gate wall in the east and an old grey town gate in the south, where the text has white carved stone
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

## Origin, 2026-12-24

Seen after the bake nb1233, v105212-eyes.png and v105212-play.png in storage/topics/feat-633/review-43/claude-1221/after-bake-1224/. The east wall is look/timber/gate taken from the neighbour 105219. Needs a bake. feat/town-hillside-1224 and feat/rivendell-town-plan-1224 change this pair of rooms: check there first. Triage: storage/topics/feat-633/review-43/claude-1221/after-bake-triage-1224.md

## Checked against the hillside 2026-12-24

Read offline at 6eb11bf23f; the edge step was not run. East: the shared line lies at y -22.5 to -21.5 now and both floors at 9.2, so the white stair in the pictures goes and the two floors meet. The timber stays: the wall is owned by 105219, whose reading in data/overlays/readings_materials.json takes walls: timber from a home two rooms away (how: building), not from its own words, which name a white wooden platform with flowerboxes and a roof and no wall. The same guess stands on 105220 and 105222. Needed: a hand materials row for 105219 and 105220 without that wall (culture elven), or the reading rule not taking walls from a home into an open pavilion; then the edge step. South: the edge 8050 north, 105212 south is unchanged by the new cells (y -26.5, both floors 4.6). Its record in the last kept bake has kit elven (wallkits/elven/gate-open) on both faces, because both rooms are read as open to the sky; the north and west faces of 105212 have kit rivendell_house, the white one. Needed: the white kit on that side for both rooms.
