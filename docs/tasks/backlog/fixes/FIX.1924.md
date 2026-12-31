---
id: "FIX.1924"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
track: "Bugfixing"
---

# FIX.1924 — A cave entrance inside one place is a grey box before the hill, its rock roof stands out as a lid (112161 west)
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

## Cause (study of 2026-12-26)

Three causes. A found rock door hung from the cave side lays its recess out over the land (way_looks/inlay_look.gd; ways 112161|112162, 1124|1125, 8713|109276, 98062|98065). The hill's cap is at most 3.3 high while the cave's roof reaches 6.1 (bake/cave_shell/mesh.py rock_top(), rooms.py top 2.6; 62 cave rooms beside open ones). Cave mouths are given only to edges of kind drawn (bake/planes/mouth_choice.py ways_in()), so 73 level ways from open land into a cave inside one place (49 places) have none. Study: storage/topics/goblin-shape/round-1226/41-picture-faults-REPORT.md (arch), pictures shots/nb1226.

## Cause 1 built, not baked

Branch fix/1924-cave-entrances-1226 @ edadf211ba: the row names the land's face and a leaf hung from the cave's side is turned to it; 3 ways change (112161-112162, 1124-1125, 98062-98065). Open: the hill cap over caves (feat/orc-caves-776-1226) and a mouth for the 69 ways between land and cave inside one place, which needs a design. Needs a bake, rock_door_size_smoke and pictures from both sides.

## In main 2026-12-27

Cause A (edadf211ba) and the hill closing over a cave's roof (3efcf59ea7) are in origin/main. Open: a mouth for the 69 level ways between land and a cave inside one place, which needs a design. Checked from git only.

## Note 2026-12-27

Design reviewed 27 Dec (storage/topics/goblin-shape/round-1227-mouths/DESIGN.md): 30 true mouths inside places (20 visible, 10 hidden). Two causes in the cave shell: mouth_face() closes the hill with a flat panel; a kit doorway nobody draws still cuts a straight neck. Slices 1-2 (visible ways) in work on feat/cave-mouths-inside-1924-1227; hidden ways, world-land side, ice and earth follow.

## Note 2026-12-27

Paused by the user, moved to the laptop. feat/cave-mouths-inside-1924-1227 @ 4d1081be7b, unfinished: one red sight-line test in test_cave_hill, the face still a slab, openings lower than today's. Handover on arch: mume/storage/topics/goblin-shape/HANDOVER-LAPTOP-2026-12-27.md

## Note 2026-12-31

31 Dec, D6: still open in code: mouth_choice.ways_in() takes drawn edges only; today's bake does not change it. Unfinished build feat/cave-mouths-inside-1924-1227 @ 4d1081be7b needs its own worker.
