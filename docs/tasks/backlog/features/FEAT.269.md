---
id: "FEAT.269"
kind: "feature"
status: "done"
priority: "P3"
area: "feature"
renamed_from: []
owner: "unassigned"
closed: "2026-12-12"
---

# FEAT.269 — Kind decisions: how each thing the rooms name is shown (props, terrain, ground cover, models)
## Goal and scope

The discovery run (tools/discover.py, run discover-1 on 2026-11-11, $0.29) grouped every thing the room descriptions
name into kinds: 1,408 kinds from 77,517 mentions (data/world/discovery/discovered_kinds.json). A kind decision is one
rule per kind on how the game shows it. The rule goes in data/vocab/kind_decisions.json, whose `_comment` gives the row
format:

- `prop:<kind>`: an existing prop;
- `prop_new`: a new prop;
- `meshy`: a new model;
- `land_feature`: drawn by the terrain;
- `landmark`;
- `none`: not drawn.

Each rule also has a state: draw_now, parked or never. Until these rules exist, the readings don't turn into props,
and the room card's Missing line stays long.

**Parked by the user (2026-11-12): "Keep the props decision for later."** This ticket holds the open discussion.

## Open discussion (the coordinator's proposal, not yet agreed)

- **108 kinds the game already has a prop for** (well, tent, campfire, ruins, table, banner, statue …), 23,569 mentions:
  `prop:<kind>`, draw_now. Draft: `storage-notes/readings/kind_decisions-draft-108-2026-11-12.json`. It is not in
  kind_decisions.json.
- **274 more kinds with 20 or more mentions**, four group rules:
  1. **Living things** (person, orc, troll, bird, wolf, deer, spider, horse): not props, because the game shows real
     people and mobs. Statues and carvings of them are the exception.
  2. **Land words** (rock, stone, pile, track, field, hole, root, stump, forest): to the terrain.
  3. **Plants** (grass, flower, weed, moss, fern, reed, crop, mushroom): to ground cover, with the land-cover work.
  4. **Built things** (wall, fence, stair, door, gate, tower, window, pillar, fireplace, sign, carving): new props or
     models, after checking keep/meshy (about 540 made) first.
- **Kinds seen once or twice:** kept and parked, never dropped.

## Acceptance

- data/vocab/kind_decisions.json holds a row for every kind with 20 or more mentions, each with an owner.
- The props merge (bake) reads it, and the room record shows parked kinds as Missing (parked).

## Decisions and evidence

- The plan: `storage-notes/reviews/fable-room-record-2026-11-12.md`, section 8, step 2.
- Related: FEAT.267 (room database and room book).

## The user's verdict (2026-12-12)

> "close"

Closed.
