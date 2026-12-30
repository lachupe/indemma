---
id: "FIX.2287"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
track: "House kit track"
---

# FIX.2287 — Turned and open faces left in house part models, and thirteen slits in the orc camp gate pillars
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

## Measured 2026-12-29 (third review of the house parts)

tests/test_house_parts_winding.py (branch feat/missing-house-parts-1229) holds an exceptions table of models that still have turned faces or faces open to the lit side. Counts are turned / open to the lit side / real slits (a see-through gap), and why each file is listed. camp-gate-pillar-left: 123 turned (0.83 m2), 105 open (0.46 m2), 4 slits of 146 cm2, all above 3 m. camp-gate-pillar-right: 111 (0.49 m2), 85 (0.35 m2), 9 slits of 286 cm2, 203 cm2 of them below 3 m. These are the 13 slits to mend; the other listed faces of the two pillars are outer faces of logs, nearly all with another log's face within 3 cm behind, so they read as a small step and nothing shows through. bay-logs-mended: 23 turned, 21 open, 3 slits of 218 cm2 below 3 m. mallorn-bole: 37 (1.09 m2), 31 (0.81 m2), 1 slit of 187 cm2 above 3 m. stockade-patched: 6, 3, 1 slit of 88 cm2. bay-logs-half: 21, 17, 1 slit of 39 cm2. No slits, listed for turned or open faces alone: lid-end 26 (10 open), stockade-a 14 (14), stockade-b 4 (3), bay-watch 1 (1), earth_walls/gate 2 (0). lorien_blades is skipped by name as two-sided; whether the client draws it from both sides is not checked. All from ray and winding measurements on the model files; no look in the client.
