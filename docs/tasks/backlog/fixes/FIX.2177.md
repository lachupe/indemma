---
id: "FIX.2177"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
track: "House kit track"
---

# FIX.2177 — Bree houses: planned windows that lie across a joint of two wall pieces are not drawn (18 windows, 9 houses, a lead)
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

## Note 2026-12-28

Found with FIX.1627: side_kit_draw.gd bay_glass draws a window only where one edge's wall span covers its whole frame; a window across the split of two edges is dropped by both, while the crown's outer casing and shutters still stand there. A rule on the plot rows flags 18 of 197 ground windows in 117079 117641 117652 117657 117658 117693 117699 117705 119463; not checked against the baked wall spans or a picture. First step: check them with the condition in test_bree_crowns' four-window test, then one picture. Details: storage/topics/fix-1627/build.md.

## Note 2026-12-28

Computed on the world of nb5 (2026-12-28): 13 of the 18 flagged windows are drawn, 5 are not. Three lie across a join (117657 north and south, 117693 east) and are cured in the drawing: 1e7f19eff3 on feat/small-places-hobbit3-1228, engine test and picture open. Across Bree 11 more have no wall of their own behind them (7 on open or held sides, 4 on walls shared by two houses): the plan should drop or move their casing. List: storage/topics/house-kit-1228/SMALL-PLACES.md.

## Note 2026-12-28

28 Dec: in feat/small-places-hobbit3-1228 @ 3311ef957a, handed to Bake; window test fixed and green.
