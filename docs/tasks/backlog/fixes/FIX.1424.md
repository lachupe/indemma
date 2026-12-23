---
id: "FIX.1424"
kind: "fix"
status: "needs-verification"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "The baked place of every prop is the place the game draws; the game's own search for a place counts zero in Bree"}
topic_plan: "docs/plan/house-kit-track.md"
fast_check: "A made-up room with a thick wall: PropPlan.placement in the bake keeps a bed clear of the wall face"
deep_check: "Replay all rooms: props moved at load before and after"
landed: "04366cd1c0f1 2026-12-23"
stage: "live"
stage_note: "Missing to close: an independent review; a named check (a test_*.py, *_smoke or indemma-libs:TestName that proves it) \u00b7 planned: scenario \u00b7 The baked place of every prop is the place the game draws; the game's own search for a place counts zero in Bree \u00b7 name the builder with ticket_review.py attribute FIX.1424 --session=ID"
---

# FIX.1424 — The bake places furniture through walls and the game moves it at load (the bed of 117660, about 65 pieces in 56 Bree rooms)
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- Bake and game place a prop by one rule that knows the wall's inner face.
- The reader of the wall faces moves from `src/runtime` to `src/shared`, so that the bake may use it, and the bake declares what it reads.
- The game moves no baked prop at load, or says which and why.

For the player MAPEDIT.1482 is met: the bed stands inside, because the game corrects it. Cause: `<storage>/topics/feat-633/review-43/claude-1221/partial-reports.md`, cause 7.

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
