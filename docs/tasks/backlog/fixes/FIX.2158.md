---
id: "FIX.2158"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
---

# FIX.2158 — Elven tents (1585-1588, 1590) and the shepherdess' log cabin (581, 582) get grey slate roofs: cloth and thatch instead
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

## Seen, 2026-12-28 (trial bake for FEAT.842/848)

Pictures <storage>/topics/feat-842/trial/1592-wide.png, 1602-play.png, 581-play.png. The five cloth tents of the elven village have wall_look canvas, but a slate tile roof with elven gable boards stands on each; their reading says roof timber (implied) and kit_roofed true. The planned elven roofs skip them on purpose ('a tent is its own cover', house-parts.md), so the older roof drawer still covers them. Same data on main before FEAT.842. The kitchen 582 of the log cabin has the same slate roof over its log walls when seen from 581, while the cabin's outer model has thatch. Acceptance: each tent is covered by cloth, the cabin by thatch as outside; no other elven roof changes. To find first: which drawer picks slate for an elven room without a planned roof, and whether other tents and log rooms on the map are hit. Capture rooms: 1585 1587 1590 581 582.

## Cause and reach, 2026-12-28

Cause: rooms without a planned roof get the older lid; src/runtime/rooms/map_roof.gd picks 'elven' slate from the culture alone and never reads wall_look. Reach: 36 cloth or leather rooms wear a house roof (5 elven slate, 31 of other peoples by chance), and 6 log rooms the elven one (581 582 15005 15006 113409 113486). Traced in code and data, not run. No cloth roof look exists. Proposal: a plain cloth cover in map_roof.gd chosen from wall_look canvas/leather for all 36; the cabin's thatch from its outer model as a room crown. map_roof.gd is changed on integration/rivendell-valley-1228 (Codex), so this starts after that lands. The user decides whether all 36 tents or only the 5. <storage>/topics/fix-2158/cause.md
