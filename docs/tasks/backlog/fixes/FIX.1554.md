---
id: "FIX.1554"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
---

# FIX.1554 — Realistic plant textures are greyed and browned by a filter made for toy-coloured packs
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

## Goal, cause and proposal 2026-12-23

The user, 2026-12-23, on Vegetation's plant sheets: 'every colour change on your screenshots seems incorrect. Why is "game colour" like this?' and 'Align with graphics session first. This seems to be some thinking-error'. First part of idea 4 of FEAT.624 (materials that match), which the user agreed to the same day. Cause, read in code on main: Palette.shade() keeps SATURATION 0.2 of a texture's own colour and multiplies by the room tint, COUNTRY b0ac98 (0.69/0.67/0.60 in sRGB, the space the shader multiplies in). toned() divides by COUNTRY for the flat Nature Kit tones; textured models get no such division, so they are greyed and darkened. Example, computed: leaf 72,100,50 becomes 60,62,49. Palette.SATURATION_META has no writer left: b132139516 (FEAT.113, 2026-12-21) removed it from nature_meshes.gd; before, a bush could keep more of its own colour. Proposal: models with natural textures carry their own colour share, and the region tint works relative to COUNTRY for them, as for the flat tones. Mirkwood, Lorien and other regions keep their lean. Toy packs, rock and walls stay as they are. The light of FEAT.712 is not changed to make up for it. Owner: Graphics for the rule in Palette; Vegetation names the plants it applies to and their right colours. The user sees before and after game pictures before it lands.

## Vegetation's answer 2026-12-23

Correction: b132139516 did not cause the grey. The removed line served three bushes only, which became built leaves with chosen colours in the same commit; its old gain was about 1/COUNTRY, a hand correction of this same rule. List of plants and starting shares: <storage>/topics/vegetation-1221/plants-1554.md, means in plant-colours.txt. Shares: leafy 0.75, strong yellow-green packs 0.55, flowers 0.9, dead wood and straw 0.7. By the same rule: the tripo trees in nature_kit.gd. Take out hand corrections that would count twice: plant tints in rules.json, the Lorien and Mirkwood rows of tree_trial.json, RoomTrees.TREE_BARK, KitDarken gain. Check FieldFoliage's LEAF_COLOUR. Keep the shares in a runtime table, not in a bake input.

## Order, the user 2026-12-23

Asked whether the plant colours come before the evening step (recommended yes), the user: 'Yes'.
