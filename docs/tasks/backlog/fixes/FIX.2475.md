---
id: "FIX.2475"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
---

# FIX.2475 — Ost-in-Edhil: the ground round an open upper room is drawn at the lowest storey, 9 m too low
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

## Cause 2026-12-31

MapWindow.surround_storey() returned the town's lowest storey (-2) for a body on storey 0, so FrameLand.drawn_heights() pressed all land of storeys above it down to -9.05. Same code and storey facts on main before bake1231b. Rule of the fix: the land is not cut under the highest open ground (a room under the open sky the land takes its height from) at or below the body. By the baked files it also raises the ground in Valinor, the Old Castle (road and field on storey 1), the mountain alley 7808-7810 and Fornost's 3980; Rivendell, Tharbad and Lorien keep theirs. Pictures of the fault: storage/topics/edhil-1230/view13375-1231b.
