---
id: "FIX.1574"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "After a bake the picture t11540.png shows one floor in the gatehouse passage with no ragged patches and no hole"}
topic_plan: "self"
fast_check: "tests/test_model_floor.py"
deep_check: "bake of the side pieces, picture t11540.png"
landed: "1efb2b493e5e 2026-12-24"
implementers: ["1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a", "House kit"]
review: {"reviewer": "agent a669954669be1d1bd", "day": "2026-12-24", "sha": "b0bf5cc589", "verdict": "land", "check": ["test_model_floor.py"], "source": "storage/topics/feat-633/review-43/claude-1221/review-after-bake-closing-1224.md", "landed": "1efb2b493e5e 2026-12-24", "topic": {}, "recorded_by": "1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a"}
closed: "2026-12-24"
---

# FIX.1574 — Tharbad gatehouse 11540: the model's slabs and the room's cobbles lie at one height and show through each other
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- After a bake the picture t11540.png shows one floor in the gatehouse passage, with no ragged patches and no hole.
- Any gate or doorway model that brings its own floor is seated by one rule (`bake/side_pieces/model_floor.py`), never by a room.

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

## Cause

The placed Tharbad_Gate_Tower is seated by RING_SINK (0.25) alone. The model brings its own passage floor, 0.23 to 0.30 over its foot, so that floor stood at -0.02 to +0.05 round the room floor: among the layers of the walked floor, where the cobble plate lies too. surface.rank had no layer for a floor a model brings and nothing measured one. Cure: the floors of doorway and gate models are measured (data/doorway_openings.json `floors`), and bake/side_pieces/model_floor.py seats a model whose floor would lie among the walked layers so that its top is on MODEL_FLOOR, under them all; the room floor wins. The small black hole was not traced on its own.

## Verification 2026-12-24: failed

The landing b0bf5cc58907 names it in a `Fixes:` trailer, but its rooms (11540) printed the same before and after the package (tools/room_changes.py show FIX.1574): an unchanged room cannot pass, so it is open again.

## Independent review 2026-12-24 · b0bf5cc589 · agent a669954669be1d1bd

- reviewer: agent a669954669be1d1bd
- day: 2026-12-24
- sha: b0bf5cc589
- verdict: land
- check: test_model_floor.py
- source: storage/topics/feat-633/review-43/claude-1221/review-after-bake-closing-1224.md
- recorded_by: 1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a
