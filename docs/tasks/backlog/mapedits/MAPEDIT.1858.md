---
id: "MAPEDIT.1858"
kind: "mapedit"
status: "open"
priority: "P3"
area: "geometry/presentation"
renamed_from: []
owner: "bugs-water"
verification: {"visual": "21792 west way and 3184 show arches and 2434 shows its railing, after the bake"}
topic_plan: "self"
fast_check: "the bridge model test named at review"
deep_check: "pictures of 21792 west, 3184 and 2434 after the bake"
implementers: ["bugs-water", "e093e5f8-8aca-458c-b34c-d25e6a3335c5"]
stage: "in-progress"
branch: "mapedit/water-bake-0102"
worktree: "bugs-water-0102-857786"
assignment: {"session": "e093e5f8-8aca-458c-b34c-d25e6a3335c5", "name": "bugs-water", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "bugs-water-0102-857786", "branch": "mapedit/water-bake-0102", "started": "2027-01-02T08:05:39Z"}
---

# MAPEDIT.1858 — Bridges 21792 (west way) and 3184 are flat grey slabs where the words tell of arches

## Acceptance

- 21792: its west way belongs to the old stone bridge, in its stone, and is no grey slab.
- 3184: the Brandywine Bridge stands on arches.
- 2434: the bridge has its railing and its hump.

## Validation

Pictures of the three rooms with the whole bridge in view, after the bake.

## Found by the map edit session, 2027-01-02

Seen in pictures of 2027-01-01 (storage/tmp/cave-door, verify-0101*). Also 2434: its railing and the toy hill model are missing.

## Request 2027-01-02

Capture rooms: 21792, 3184, 2434 Request: the map edit session's own find in pictures. Bridges 21792 (west way) and 3184 are flat grey slabs although the words tell of arches; 2434 lacks its railing and the toy hill model.

## Cause and change 2027-01-02

21792 west, 96230 and 21954: nothing read the row's own word `arch`; a flag and the bridge's kind decided instead. BridgeCatalogue.arches() now reads the word and the flags are gone. 3184 had no model and was drawn as a grey slab; it takes br1219_stone_arch, with its undo in the row. Branch mapedit/water-bake-0102 @ bc6e5533f5 (data/props/bridges.json is a bake input, so it needs the next bake).
2434: its rails were there but ran straight under the arched deck: FIX.2549, no bake. The hill miniature of Hobbiton is drawn beside 2434, seen in a picture of the live map; nothing to do there.
