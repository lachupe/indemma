---
id: "FEAT.766"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {}
---

# FEAT.766 — Rivendell: the elven look of the user's pictures on every house (shingles, patina, open gables, leaf columns)
## Goal and scope

Request: the user, 2026-12-24, on two film pictures of Rivendell: "Go for the style on the pictures, sewrch for some more yourself. Get some lore, tolkien writings etc"; on the samples: "May rivendell skip the samples and just keep working?"
Outcome: every elven house of Rivendell wears small weathered grey-green shingles, dark patina crests, finials, struts and lanterns, cream stone, and open carved gables by the rules of the house plan. The Grey Havens, the bridge 111186 (white tile) and the cottage 95144 (grey slate) keep their own.
Depends on: the planned roofs, parts and walls need no bake (branch feat/rivendell-palette-1224); the lids outside the plan need one (branch feat/rivendell-look-bake-1224).
Constraints: revises ADR 0174 and 0530 (a new ADR lands with the branch); nothing may hint at a hidden way; no film piece is copied; the pictures are private.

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
