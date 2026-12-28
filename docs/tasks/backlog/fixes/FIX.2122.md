---
id: "FIX.2122"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "Every detail level of a piece reads the same stand-in shape as the piece's own row"}
topic_plan: "self"
fast_check: "test_model_stand_ins.py"
deep_check: "quick_gate.sh --landing"
implementers: ["Bugfixing Ten 1227", "Sonnet worker fix-2122", "ded4d561-b1d6-4c56-a017-a64247ae6413"]
landed: "6aa5af2f2b91 2026-12-28"
landed_work: "e8dffe2b7985"
review: {"reviewer": "Opus reviewer ae327460290f42766 (independent, read only)", "model": "opus", "day": "2026-12-28", "sha": "6aa5af2f2b91", "verdict": "land", "check": ["test_model_stand_ins.py"], "source": "storage/bugfixing-ten-1227/review.md, Round 3", "topic": {}, "recorded_by": "ded4d561-b1d6-4c56-a017-a64247ae6413", "landed": "6aa5af2f2b91 2026-12-28"}
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.2122 — Detail-level model files lose their piece's loading stand-in (the Beorn byre's far levels read block)
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- Every file in a piece's `lod` list gets the stand-in shape of the piece's own row; beorn-byre_LOD1.glb and beorn-byre_LOD2.glb read house.
- A test holds that every level of a piece reads the same shape.

## Validation

Test-only proof: test_model_stand_ins.py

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

## Cause 2026-12-27

tools/model_stand_ins.gd _pieces() keys a piece's row by its `path` only, so a file named in the row's `lod` list gets no `stand_in` and falls to the folder and name words. vale_beorn_byre is declared house; beorn-byre_LOD1.glb and _LOD2.glb are written as block (main da3e28cd31 still holds house in data/render/model_stand_ins.json, so the next run of the tool changes them). claude/mapedit-homestead-1227-52a89e @ 6aa60fe660 carries the tool's block values. Fix: give the lod files their piece's row in _pieces(), run the tool, and hold it with a test that every level of a piece reads the same shape.

## Independent review 2026-12-28 · 6aa5af2f2b91 · Opus reviewer ae327460290f42766 (independent, read only)

- reviewer: Opus reviewer ae327460290f42766 (independent, read only)
- model: opus
- day: 2026-12-28
- sha: 6aa5af2f2b91
- verdict: land
- check: test_model_stand_ins.py
- source: storage/bugfixing-ten-1227/review.md, Round 3
- recorded_by: ded4d561-b1d6-4c56-a017-a64247ae6413

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
