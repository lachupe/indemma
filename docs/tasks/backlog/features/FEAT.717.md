---
id: "FEAT.717"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "Graphics"
verification: {"visual": "The named rooms, before and after from the play camera, judged by the user"}
topic_plan: "docs/plan/visuals-track.md"
fast_check: "room_materials_smoke"
deep_check: "Laptop pictures of the named rooms on Forward+ and Mobile"
implementers: ["3b786bc1-5468-50ca-bf93-782cf7ba770d", "Graphics"]
stage: "in-progress"
branch: "feat/named-trees-717"
worktree: "mume3d-trees717"
assignment: {"session": "3b786bc1-5468-50ca-bf93-782cf7ba770d", "name": "Graphics", "machine": "archalpha", "worktree": "mume3d-trees717", "branch": "feat/named-trees-717", "started": "2026-12-22T00:05:22Z"}
---

# FEAT.717 — Trees named in a room's text get the size, place and kind the words give
## Goal and scope

The user, 2026-12-21: "Then finish Bree. Is there a tree somewhere in bree?" Step 7 of the [Bree plan](../../../plan/bree-finish.md), part of [FEAT.624](FEAT.624.md).

Today every tree a room's text names is drawn at most 5.6 m high, in a corner of the room, and its kind is drawn by lot. The oak in the middle of Oak Hill Road's crossing (117711, "A humongous oak tree stands proudly in the middle of the intersection.") is a beech in a corner by the data. The room reading's size, place and kind are stored and never read.

Outcome: a rule for every named tree in the game, seen first in Bree.

- Size from the reading: ordinary, large, massive, each clearly different beside a house.
- Kind from the words: oaks are oaks, fruit trees use the apple models.
- Place from the words: middle, either side of the road, between two trees. A plural is never one tree.
- Crowns over a street open for the camera, and the way through stays clear.

Fact and owner: a prop's size, place and kind, `data/props/rules.json` row "tree" with the prop placing code. The owner is confirmed at pickup with `tools/facts.py who`.

## Acceptance

- 117711: the oak stands in the middle and is the largest tree in Bree. The statue stands between two large trees.
- 117713: tall oaks line both sides of the road. 117631 and 117728: one stately tree. 117708: fruit trees in front of houses. 117719 and 117723: big trees over the yard and the street.
- No tree stands in a house, on a way or in a door. A tree that finds no place is reported.
- The player, exits and occupants under the crowns stay visible.

## Validation

Capture rooms: 117711 117713 117631 117728 117708 117719 117723

Count of named trees over the whole map by size, kind and place, before and after. One capture of 117631 on Trees full and light shows whether crowns have flat plates up close.

## Decisions and evidence

- Room by room, with the words and what the data holds now: `<storage>/topics/bree-finish/STREET-STUDY.md`, section 1.

## Handoff / resume

Updated: 2026-12-22, Europe/Berlin
Commit: none
Implemented: nothing
Next action: start after FIX.1346 (crown dot grid), because larger crowns make that fault larger
Blockers / unverified: whether the second and third tree of a room find a place, whether stored poses hold without a bake
