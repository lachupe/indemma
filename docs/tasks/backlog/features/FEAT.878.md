---
id: "FEAT.878"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {}
---

# FEAT.878 — Small ruins: ten rooms show the ruin their words describe (first group)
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

## Rooms and words

Ten ruin rooms on open land, asked by the coordinator on 2026-12-28 as the first group. Each shows the stock pale stone clusters; give each the bought ruin models its words describe. Branch feat/small-ruins-1228. - 120888 Overgrown Ruins: "the burnt and dilapidated remains of a larger building. A broken stone wall still stands to the south, almost completely covered in vines and grass. ... a partly burnt section of a wooden floor" - 104747 Overgrown Ruins: "a partly wooden barn ... collapsed inward into a pile of rotten planks covered with ivy. The lone southern wall still stands upright" - 10232 Burned Ruins: "almost burned to the ground. A few charred beams stick up from the ground, wrapped with ivy-like plants. Seedlings of trees" - 18593 Overgrown Ruins: "A pile of stones and rotting planks, overgrown with grasses ... blackened stones and few charred remains of wood" - 15924 Crumbled Ruins: "an old farm, burned and cracked, leaving only a wooden skeleton" (to the southwest) - 14099 A Hill with Some Ruins: "a large number of small farms ... consumed by fire ... stone palisade around the farmhouses, now only a crumbled yard or two high" - 15953 Ruins of a Farmhouse: "The walls and the roof caved in, leaving nothing but a few rotting logs intact" - 15970 Ruins of a Barn: "rubble of rock and rotting wood ... the mere size of the pile suggests that it should once have been a barn" - 116735 Aged Ruins in a Lush Basin: "Two mature oak trees provide support to the leaning walls of a broken house ... rotting floorboards ... a young oak tree" - 116722 Grass-covered Ruins: "A decay-laden husk of an abandoned house ... A dead oak tree is resting across the heavily-bent bow of the house" Check: each room's outside changes against main's data, nothing covers a way, one engine shots run ordered by the lead.

## Rooms and words 2026-12-28

First group of small ruins: each room shows the ruin its words describe, from models we already own, placed by hand. Asked for by the coordinator of the house kit work. - 120888: "burnt and dilapidated remains of a larger building. A broken stone wall still stands to the south, almost completely covered in vines and grass" - 104747: "partly wooden barn standing on a firm foundation of stones ... collapsed inward into a pile of rotten planks covered with ivy. The lone southern wall still stands upright" - 10232: "almost burned to the ground. A few charred beams stick up", "wrapped with ivy-like plants. Seedlings of trees" - 18593: "A pile of stones and rotting planks, overgrown with grasses", "blackened stones and few charred remains of wood" - 15924: "crumbled ruin", "to the southwest", "old farm, burned and cracked, leaving only a wooden skeleton" - 14099: "small farms ... consumed by fire", "stone palisade around the farmhouses, now only a crumbled yard or two high", "campfire near the eastern wall" - 15953: "walls and the roof caved in, leaving nothing but a few rotting logs intact ... covered by the grass" - 15970: "rubble of rock and rotting wood", "the mere size of the pile suggests" a barn - 116735: "Two mature oak trees provide support to the leaning walls of a broken house", "young oak tree" in the floor - 116722: "A decay-laden husk of an abandoned house ... A dead oak tree is resting across the heavily-bent bow of the house" Branch: feat/small-ruins-1228. Needs a bake, then pictures.

## Goal, acceptance, validation and handoff 2026-12-28

### Goal and scope Request (the user, on the small places lot): "Can you cover the rest of the small huts and villages all over the map?" Outcome: ten ruin rooms (see Rooms and words above) show the ruin their words describe, placed by hand from models we already own, instead of the stock pale stone clusters. Constraints: the room words decide; a thing they name stays drawn; nothing covers a way. Fact and owner: land.growth (bake/surface/cover_stage.py:growth_of) also owns the accent kinds a hand row keeps out of a room (`without`); the placements are exact hand lines in data/overlays/layout_hand.json. ### Acceptance - Each of the ten rooms' outside differs from the stock one and shows the things its words name, with the ways open. - 120888: the vines are seen on the standing southern wall. - 116722: a dead oak rests across the bow of the house. - A kind refused with `without` leaves the room's cover record; other rooms are unchanged. ### Validation Fast: tests/test_small_ruins.py (what the words name stands in each room) and tests/test_cover_stage.py (a refused accent kind leaves the cover record). Deeper: a bake and the pictures from ruins-shots.sh in the house-kit-1228 topic. Visual check NOT done: no engine run. ### Handoff / resume Commit: integration/small-places-1228 @ ae6023be87 Implemented: 120888 vine pieces stand against our wall (the baked wall and vine stay replaced). 116722 has a fallen trunk hung by hand along the cabin's north side with ivy on it, in place of the baked log, tree and vines. The test pinned to an old SHA is replaced. Validation: the related Python modules pass on the committed tree, except test_overlay_check's shipped layout step (house_model values in rows this work did not touch); tools/text_check.py clean; quick_gate not run. Next action: bake (cover stage 7c among the steps), then pictures. Blockers / unverified: every visual. The 116722 trunk and its ivy are set at a height over the room floor and do not follow the ground of the hollow, so they may float or sink. The door bearing of the cabin and cottage is a guess.
