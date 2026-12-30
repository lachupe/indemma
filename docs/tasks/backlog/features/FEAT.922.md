---
id: "FEAT.922"
kind: "feature"
status: "open"
priority: "P1"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {}
---

# FEAT.922 — Replace the flat-coloured, faceted town props with models that fit the style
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

## Note 2026-12-30

The user, 2026-12-30, on storage/topics/house-kit-1228/colours/sheet.jpg: 'I hope all on the right als lower model on the left are gone? They are too cartoonish, not fitting the style'. Counted: 246 code-built models with flat faces and flat colours under the town, landmark and elven room folders of house_parts, 242 of them placed, 517 placements in data/overlays/readings.json. Census with a verdict per model (keep, swap for an existing model, textured materials, new model needed): storage/topics/house-kit-1228/cartoon/CENSUS.md, in work. First: harlond_seagull_bar_counter, rivendell_arcade_window, bree_road_oak_tree, lorien_book_case. No paid generation without the user.

## Note 2026-12-30

Census done (storage/topics/house-kit-1228/cartoon/CENSUS.md): 246 models, 517 placements. Keep 21, swap for an existing model 65 (143 placements), textured materials 133 (267), new model 27 (47, listed only). First batch in work on feat/922-quiet-props-1230: the four the user named, council chairs, Fornost columns, victory painting; textured pilot on the Hall of Mirrors bays. The tailor's counter with its scissors was refused for the Seagull Inn, the elven bookcase for Fornost's library.
