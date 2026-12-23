---
id: "FIX.1567"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
---

# FIX.1567 — Instance rooms larger than one cell: the frame's land stands above the room's relief floor and cuts it in smooth curves (Bree 117669, 117090, 117663, 117660, 117077)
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

## Found, 2026-12-23

Found by FEAT.716 in Bree pictures (storage/topics/bree-finish/1223/shots/after-forward_plus/play-117089-h13.png, play-117078-h13.png): clean curved patches of flat land lie over room floors. Cause: src/runtime/world/instance_surround.gd, the 'apart' test, hands a room's relief to FrameLand.floors_of() only when MapLayout.unit_room() holds (1x1 cell, scale 1); every other room gives its flat origin height, roofed rooms a flat socket. Measured share of floor points under the land: 117669 57 %, 117090 42 %, 117663 42 %, 117660 24 %, 117077 52 %; four 1x1 rooms 0 %. With the relief handed over for every room: 0, 7, 0, 1 and 15 %, so a smaller second cause remains. instance_floors_smoke check_land_under_floors compares flat floors only and cannot see it. Breaks the rule of FIX.504 (the land never stands over a drawn room's floor). Details: storage/topics/bree-finish/1223/ground-look.md, item 2. Same place as FEAT.689: agree with House Kit before starting.
