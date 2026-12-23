---
id: "FIX.1614"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "tools/roofs_through_floors.py names neither home"}
worker_size: "medium"
fast_check: "tests/test_roofs_through_floors.py"
deep_check: "roofs_through_floors over the baked map"
requests: ["MAPEDIT.1444"]
---

# FIX.1614 — Two Fornost homes push their roofs through the sewer rooms over them (119733 under 4018, 119734 beside 4019 and 4020)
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

## Cause

The sewer rooms 4018, 4019 and 4020 were placed by hand one storey over the ponds (FIX.78, layout_hand.json): level 1, cells (213,-12), (213,-11), (214,-11). The homes take no cell of the plan and stand at their front's side on level 0. 119733 (west of 3851) stands in the very cell under 4018, and its lid rises 3.15 to 4.35 m into that room. 119734 (north of 3852) stands beside 4020 and corner to corner with 4019, and its plot roof runs 0.36 m into them. `face_taken()` in bake/layout_py/layout_placement.py only sees a room in the home's cell when stairs join it to the front room, so the sewer never counts; and the roof of a home has no `capped` and no higher sides from the rooms around its stand, as a planned room has (tools/house_lab/past_walls.py, bake/edges/plots_beside.py `higher_sides`). Way to cure: give a home's stand the rooms over and beside it, so 119733 gets no roof over its garden (the room is open to the sky inside) and 119734 the roof that stops there. Found by the census of MAPEDIT.1444; nothing is built.
