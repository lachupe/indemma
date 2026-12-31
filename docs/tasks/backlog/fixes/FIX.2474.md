---
id: "FIX.2474"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
---

# FIX.2474 — A place with a cave shell presses open storey-0 ground to -9 m: stream bed in 13375 has a gap (ground_field_smoke)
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

## Cause and fix 2026-12-31

MapWindow.surround_storey() returned the town's lowest storey (-2) for a body on storey 0, so FrameLand.drawn_heights() pressed all land of higher storeys down to -9.05; the same on main before bake1231b. Fix on fix/edhil-ground-storey-1231 (game code, no bake): the land is not cut under the highest open ground at or below the body. It also raises the ground in Valinor, the Old Castle (storey 1), the mountain alley 7808-7810 and Fornost's 3980; Rivendell, Tharbad and Lorien keep theirs. Independent review: storage/topics/edhil-1230/review-2475.md, no fault in the rule, proof in the game still owed. FIX.2475 was the duplicate.
