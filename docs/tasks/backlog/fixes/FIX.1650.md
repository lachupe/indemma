---
id: "FIX.1650"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Bug fix tickets"
verification: {"scenario": "late side tile equals a tile posed with the models in"}
topic_plan: "self"
fast_check: "side_dial_smoke"
deep_check: "landing gate"
review: {"reviewer": "fresh reviewer FIX.1650", "day": "2026-12-24", "sha": "ecc0f2fc8bba", "verdict": "land", "check": ["side_dial_smoke"], "source": "<storage>/topics/bugfixing-1223/review-1650.md", "topic": {}, "recorded_by": "8b106d6d-3a5f-5385-ba46-db3b17e390f5"}
implementers: ["8b106d6d-3a5f-5385-ba46-db3b17e390f5", "Bug fix tickets", "worker FIX.1650"]
stage: "handed-over"
branch: "fix/1650-late-side-tiles-1224@ecc0f2fc8bba0fd69bc9dadefb0bedb4ab138c72"
worktree: "mume3d-bf-1650"
stage_note: "gate passed, no bake, contains FIX.1606"
assignment: {"session": "8b106d6d-3a5f-5385-ba46-db3b17e390f5", "name": "Bug fix tickets", "machine": "archalpha", "worktree": "mume3d-bf-1650", "branch": "fix/1650-late-side-tiles-1224@ecc0f2fc8bba0fd69bc9dadefb0bedb4ab138c72", "started": "2026-12-24T15:59:55Z"}
---

# FIX.1650 — A side piece posed before its model came keeps the stand-in's shape and facts, and its tile may be uploaded again and again
## Goal and scope

Request: none from the user; found by the review of FIX.1606 (storage/topics/bugfixing-1223/review-1606.md, finding 3). By reading, not seen in a run.

What happens: SideDraw._renew_tile (src/runtime/world/side_draw.gd:331-336) only releases a tile when a late model arrives; upload_steps (:692, :729) takes the stored pose again, which SideFill made (src/runtime/world/side_fill.gd:222) with the facts of the stand-in. So the tile keeps the stand-in's rows, mesh and material. The mesh it holds is still the stand-in, whose model is in memory by now, so the wait answers at once and the tile may be released and uploaded again repeatedly.
Outcome: a tile whose model came late is posed again from the real model, once.
Depends on: FIX.1606 (drops the stand-in's fact)
Constraints: no wait and no long work on the main thread.

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- A side tile first posed with stand-ins equals, once the models are in, a tile posed with the models in: rows, mesh, material and dial levels.
- After the last model has come, no tile is uploaded again (counted by `side_mesh_waits` and the uploads).
- A model that fails to load causes no endless renewal.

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

## Independent review 2026-12-24 · ecc0f2fc8bba · fresh reviewer FIX.1650

- reviewer: fresh reviewer FIX.1650
- day: 2026-12-24
- sha: ecc0f2fc8bba
- verdict: land
- check: side_dial_smoke
- source: <storage>/topics/bugfixing-1223/review-1650.md
- recorded_by: 8b106d6d-3a5f-5385-ba46-db3b17e390f5
