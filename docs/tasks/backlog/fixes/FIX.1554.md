---
id: "FIX.1554"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "Graphics"
verification: {"visual": "Before and after pictures at 117711, 117097, 8778, 117778 and 6552: plants show their own muted colours, Mirkwood still leans dark blue-green, rock, walls and ground are unchanged, and the user agrees"}
topic_plan: "self"
fast_check: "tests/test_plant_colours.py, plant_colour_smoke"
deep_check: "cover_plan_smoke, side_draw_smoke, gem_stand_smoke, props_smoke, variance_smoke"
implementers: ["8a4720e5-4b8c-5511-b19f-daf42d23a017", "Graphics"]
review: {"reviewer": "Exit line reviewer, wrote no code, 2026-12-24", "model": "sonnet", "day": "2026-12-24", "sha": "d715b9216f49", "verdict": "land", "check": ["plant_colour_smoke", "side_fill_smoke", "test_plant_colours.py"], "source": "<storage>/topics/bree-finish/1223/plant-review-4.md", "topic": {}, "recorded_by": "8a4720e5-4b8c-5511-b19f-daf42d23a017"}
stage: "baking"
branch: "fix/plant-colours-1554-1223"
worktree: "mume3d-plants1554"
stage_note: "package wide1224e"
assignment: {"session": "8a4720e5-4b8c-5511-b19f-daf42d23a017", "name": "Graphics", "machine": "archalpha", "worktree": "mume3d-plants1554", "branch": "fix/plant-colours-1554-1223", "started": "2026-12-23T12:28:19Z"}
---

# FIX.1554 — Realistic plant textures are greyed and browned by a filter made for toy-coloured packs
## Goal and scope

Request: the user, 2026-12-23, "every colour change on your screenshots seems incorrect. Why is 'game colour' like this?"; look wanted: "Not photorealistic, muted, not really fantasy. But close to reality."
Outcome: natural plants keep a share of their own texture's colour, by kind, and the region tint works relative to ordinary country for them. The light, the tone curve, the ground, toy packs, rock, walls and roofs do not change.
Depends on: none
Constraints: no new shader variant, materials stay shared; the user sees before and after pictures before it lands.

Fact and owner: new: plant.colour_share, src/runtime/ground/plant_colours.gd:share_of (table data/render/plant_colours.json)

## Acceptance

- A natural-textured plant in ordinary country keeps its own mean colour within its kind's share.
- Mirkwood, Lorien and the other special regions lean a plant by as much as their palette differs from ordinary country.
- Toy packs, rock, boulders, walls and roofs are drawn exactly as before.
- A plant has the same colour near and far, in rooms, on sides, as cover and in miniatures.
- The user has seen before and after game pictures and agrees.

## Validation

- tests/test_plant_colours.py: the table names known models, one group each, no other model is taken for a plant.
- plant_colour_smoke: the material's tint and saturation in ordinary country, Mirkwood and Lorien; rock and toy packs unchanged.
- cover_plan_smoke, side_draw_smoke, gem_stand_smoke, props_smoke, variance_smoke: the callers changed.
- Pictures at 117711, 117097, 8778, 117778 and 6552, before and after.

Capture rooms: 117711, 117097, 8778, 117778, 6552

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

## Left open for the next bake and for region lean

(1) The straw dye f3d98f in data/props/rules.json (kinds hay and crops) is ignored at runtime by a stopgap (PlantColours.takes_dye, group field dyed:false), because rules.json is a bake input (step 8t). The next bake removes the tint, the dyed field and takes_dye together. Likewise the dead lift and saturation keys of Lorien, Mirkwood and Dol Guldur in data/props/tree_trial.json (only the region tint b4d2cc is read again, through TreeSpecies.tone()). (2) Not region-aware, so they take ordinary country in Mirkwood and Lorien while the room's own plants lean (ticket-4 not met there): side thickets, tussocks and logs, side crowns, cover clutter (lcplants_, urgent_, desolation_ plants). Older than this branch. (3) Baked colours unchanged: far land tile accents and side crown rgb.

## Water lilies, when FIX.1552 lands

After fix/1552-water-lilies-1223 lands: add "tevy-plants/Tevy_Water_Lily_Pads": "leafy" to models in data/render/plant_colours.json (the table test refuses it before the model is installed), then check rooms 7434, 104238 and 1625: the same green in all three. Picture order sent to the laptop, board c60e2a04ad49.

## When this lands

Send Vegetation one message (they add the lily line on their branch if this lands before FIX.1552). feat/728-laptop-trees-1222 puts the middle and far levels of the Meshy trees near the camera on the Laptop setting: check that those levels take the same colour as their near models.

## The user's first look, 2026-12-23

The user, on the before/after pairs 8778 and 6552 sent by the Vegetation session with the caption 'The oaks are still too bright and yellow': 'Much better! Thanks!' Read as: the direction is right. Not yet answered: match the source pictures or stay more muted; final values not seen. A trial with the broad oak's light at 0.72 (was 0.9) is being photographed (shots/plants2-1223). Source picture's mean oak leaf 89 94 53; in game about 146 145 76.

## Second round of pictures, 2026-12-23

Broad oak at light 0.72 fits (shots/plants-pairs/117711-darker-oak.png, 6552-darker-oak.png). New fault, blocks landing: in 116267 (deep Mirkwood) the big side crowns and some undergrowth ignore the region and glow yellow-lime beside the dark green room trees (shots/plants-pairs/116267-mirkwood.png). Being fixed on the same branch, so region lean is no longer left for later. 8778 is the Northern Anduin Vale, not Mirkwood; use 116267.

## The user's decision 2026-12-24

The user, 2026-12-24 about 01:20, after the before and after pictures, on 'May the plant colours land?': 'YES asap'.

## Independent review 2026-12-23 · 6dd8390316cb · fresh indemma-reviewer subagent, wrote no code

- reviewer: fresh indemma-reviewer subagent, wrote no code
- day: 2026-12-23
- sha: 6dd8390316cb
- verdict: land
- check: plant_colour_smoke, side_fill_smoke, test_plant_colours.py
- source: storage/topics/bree-finish/1223/plant-review-3.md
- recorded_by: 8a4720e5-4b8c-5511-b19f-daf42d23a017

## Note 2026-12-24

PLEASE LAND sent for b7b687a136, with or after perf/18-warm-dressing-1224: the only red is warm_kinds_smoke, main's stale list; the trial merge 8cf7fe7980 passes it.

## Note 2026-12-24

Vegetation adds the rows for its new small plants and the water lilies to data/render/plant_colours.json on its own branch once this is on main (board 3bdd2156b446): nettle, cattail, sedge, lily pads leafy; clover, heather flowers; wildflowers flowers_mild. Agreed; nothing left for Graphics there.

## Note 2026-12-24

2026-12-24 09:25: joined with perf/18-warm-dressing-1224 as 8cf7fe7980 the landing gate PASSED (8 smokes, 30 modules); sent to the coordinator.

## Independent review 2026-12-24 · d715b9216f49 · Exit line reviewer, wrote no code, 2026-12-24

- reviewer: Exit line reviewer, wrote no code, 2026-12-24
- model: sonnet
- day: 2026-12-24
- sha: d715b9216f49
- verdict: land
- check: plant_colour_smoke, side_fill_smoke, test_plant_colours.py
- source: <storage>/topics/bree-finish/1223/plant-review-4.md
- recorded_by: 8a4720e5-4b8c-5511-b19f-daf42d23a017
