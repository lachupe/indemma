---
id: "FIX.1492"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
---

# FIX.1492 — On Mobile and Compatibility, figures do not fade in and out at doors: only Forward+ draws a mesh's transparency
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

## Evidence, 2026-12-22

Found by the review of FEAT.524's fading. Godot 4.7.2's class reference on GeometryInstance3D.transparency: only supported on Forward+, ignored on Mobile and Compatibility; the renderer source agrees. BodyFade.apply() fades figures at doors with it, so on Mobile (the automatic choice on integrated graphics, ADR 0031) a figure pops in and out at a door. BodyFade.veil() (branch feat/skill-fade-524-1222) shows the way with MaterialLibrary.see_through(); a fade needs steps, so mind the number of twins (one per material and opacity). Done: a figure walking in or out fades on all three renderers, seen in a picture on Mobile.
