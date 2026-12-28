---
id: "FIX.2187"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "House kit Rivendell"
verification: {"scenario": "Painted relief and silver distinct from stone in shade, entrance and stairs clear"}
topic_plan: "self"
fast_check: "tests/test_rivendell_entrance_vineyard.py"
deep_check: "Compare 8036 and 8037 with NB5 at noon"
stage: "in-progress"
branch: "fix/rv-painted-1228"
worktree: "mume3d-rv-painted-1228"
stage_note: "Refine archway paint, carved relief and silver plaque using MUME room 8037."
assignment: {"session": "01a2b484-7cd8-7d62-942e-dcd483625d8a", "name": "House kit Rivendell", "machine": "archalpha", "worktree": "mume3d-rv-painted-1228", "branch": "fix/rv-painted-1228", "started": "2026-12-28T15:28:01Z"}
implementers: ["01a2b484-7cd8-7d62-942e-dcd483625d8a", "House kit Rivendell"]
review: {"reviewer": "review_bays and review_bays_fresh", "model": "Codex", "day": "2026-12-28", "sha": "f369515edfb1", "verdict": "land", "check": ["test_rivendell_entrance_vineyard.py"], "remaining": "Check noon contrast from 8036 east and reverse at 8037", "source": "storage/topics/rivendell-final-1228/paint-review.md and paint-fresh.md", "topic": {}, "recorded_by": "01a2b484-7cd8-7d62-942e-dcd483625d8a"}
---

# FIX.2187 — Rivendell 8037 painted arch and silver plaque look flat and dark under the gallery
## Goal and scope

Request: “What is this archway? Is it really in the text? in the books? The look is a bit plain, texture, surface” See storage/topics/rivendell-final-1228/walk/06-house.png.
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- From 8036 east and the courtyard side, painted relief and the silver plaque above the arch stand out in gallery shade. Preserve aperture, upper floor and stair clearance.
- Preserve the three piece identifiers, existing stand and shape bounds. Keep unrelated buildings and lighting unchanged.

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

## Independent review 2026-12-28 · f369515edfb1 · review_bays and review_bays_fresh

- reviewer: review_bays and review_bays_fresh
- model: Codex
- day: 2026-12-28
- sha: f369515edfb1
- verdict: land
- check: test_rivendell_entrance_vineyard.py
- remaining: Check noon contrast from 8036 east and reverse at 8037
- source: storage/topics/rivendell-final-1228/paint-review.md and paint-fresh.md
- recorded_by: 01a2b484-7cd8-7d62-942e-dcd483625d8a
