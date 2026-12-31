---
id: "FIX.2497"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
---

# FIX.2497 — Forlond at Armazac’s Entrance (1761 north): close the two slits in the marble relief and check the interrupted carving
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

## Note 2027-01-01

Capture rooms: 1761 Latest release 7905a77fa8, storage/topics/havens-1810/landed-7905a77fa8/pics/inlay-1761.png. North is an ornamental marble face with diamonds. Keep the two existing ways and never add a north exit or signal a clickable door. I measured havens-arcane-inlay.glb at 2048 samples per model unit. Positive-Z triangles alone have 2–5 cm gaps at 17–18% and 81–83% of width at installed height. Opposite winding covers these columns. The file requests doubleSided. Inspect runtime culling, wall penetration, then add a recessed matching backing if needed. No new generation. Check the separate broken relief strips at the wall seams, including 1683 west. See storage/readings/havens-replace/review-1231/holes.py.
