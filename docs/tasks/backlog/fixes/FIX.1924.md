---
id: "FIX.1924"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "Bugfixing"
track: "Bugfixing"
verification: {"scenario": "Game pictures at the built mouths show broken rock growing out of the hill, no slab or lid"}
topic_plan: "self"
fast_check: "tests/test_cave_hill.py"
deep_check: "game pictures at hour 12, clear weather"
implementers: ["2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "Bugfixing"]
stage: "in-progress"
branch: "fix/rims-covers-bake-1231"
worktree: "mume3d-bf-2426"
assignment: {"session": "2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-2426", "branch": "fix/rims-covers-bake-1231", "started": "2026-12-31T09:14:37Z"}
---

# FIX.1924 — A cave entrance inside one place is a grey box before the hill, its rock roof stands out as a lid (112161 west)
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- Every way the rule of rooms.natural_mouth() takes onto land of its own place shows broken rock growing out of the hill, with no upright slab, lid, edge or crack, from the land and from inside (game pictures at hour 12, clear weather).
- The opening is not smaller than the way's own clear window (ADR 0558) and the way stays walkable (tests/test_cave_hill.py).
- Ways the rule does not take keep their meshes; a hidden way shows nothing until found.

## Validation

tests/test_cave_hill.py; game pictures of the built ways listed in the note of 31 Dec (D7).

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

## Note 2026-12-31 (D7): the two notes before this one are out of date

The build is not "unfinished and unmerged". 4d1081be7b and seven later commits (76721255b4, 42eb4b1f0a, 18abe26843, 9403e754b0, 10375b0bb0, 65746c9346, bb9cb9e40d; 27 and 28 Dec) are in main and in the bake of 30 Dec. Active module: bake/cave_shell/mouths.py (fact shell.natural_mouth, owner rooms.natural_mouth()), called from mesh.opened_mouths(). mouth_choice.ways_in(), which D6 read, is the other side (cuts in world land), not this.

Replay of the rule over the baked edge table (not read back from the meshes): of the 20 visible ways of the design, 14 have the new mouth (1498, 1506>1500, 6923>119854, 7911, 7916, 8594, 13752, 99973, 111985, 112158, 116196, 118026, 121977, 121983), plus the harmless extra 116207. 6 have none because their land room is a room of the world (543, 2259, 5490, 8274, 15279, 113195). The 10 hidden ways have none.

Handover section 3 (HANDOVER-LAPTOP-2026-12-27.md) today: seven commits "not ready" no (merged); slab and mouths.porch()/face() no (both functions are gone, the front follows the hill's cut edge); openings lower than today no by 76721255b4's rule, not measured again; red sight-line test: see the test run named in d7-findings.md. Still true: necks not built (field.necks() takes a framed window at a way out whatever natural_mouth() says; four of the 14 name a kit doorway); hidden ways and the land side of the world-land ways not built; the patch at 112157 and the strip at 7912 not looked into unless the pictures of 31 Dec show them gone.

## Note 2026-12-31

31 Dec, pictures of main 2081f0838b looked at by Bugfixing (storage/topics/bugfixing-1230/mouths-main.jpg): 7912, 8595 and 112157 have a natural mouth in a rounded hill, from both sides. Left: 116197 keeps a straight kit neck (next slice), a lighter flat patch over the opening at 112157 from inside, dark upright panels to both sides behind the hill at 7912, 112161 a slab door in a flat-topped block.
