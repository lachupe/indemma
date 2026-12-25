---
id: "FEAT.229"
kind: "feature"
status: "done"
priority: "P2"
area: "bake/instances"
renamed_from: []
owner: "unassigned"
user_word: {"quote": "Close", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25 (pasted cities and instances list)", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# FEAT.229 — Late phase of the instances: Pony-style special buildings, the Ost-in-Edhil complex, plinths and new icon kinds
## Goal and scope

Split from FEAT.228 (the user via the coordinator, 2026-11-10): what comes after FEAT.224 has given every space its
type, its `site` and a generic building, mouth or camp laid by the bake. Four parts:
- **Special buildings, the Pony recipe** (FEAT.228 R9): a modelled building standing over its own rooms on the map, its
  rooms shown only when entered (the Prancing Pony today: tools/place_by_hand/prancing_pony.json, the miniature's hand
  `model` res://assets/town/meshy-mannish/Prancing_Pony_Inn.glb, the rooms re-laid under the model's porch, FIX.117).
  The recipe, reusable: (1) a model of the building whose door matches the entrance row's side and facing (a model
  request per building, docs/model-requests.md); (2) the space shown as a miniature in its own cells, its rooms re-laid
  in the model's footprint so the door room stands under the model's door (a hand layout or a layout rule from the
  model's door offset, `model_shift`); (3) the model stands over the rooms and comes off when the body enters (the
  existing miniature-with-model mode); (4) the bake levels a plinth under the footprint and lays the approach to the
  door; (5) the interior plan by place.kind and scale (common room, stair, upper rooms), FEAT.228 R9.
- **Complex** (FEAT.228 R8): Ost-in-Edhil (151 rooms, icon town) as one complex with several storeys over one
  footprint; the world frame shows the footprint's building, the frames stack inside (MAPEDIT.537/538/540/541/544).
- **Plinths / footprints** (FEAT.228 R6): a built room with a laid floor stands on a level plinth the land meets (the
  Tharbad temple 12343-12345, MAPEDIT.530); halls and temples on a level plinth (user decision 2026-11-11).
- **New icon kinds** (FEAT.228 R10): ruin, temple, inn, waterfall, bridge, gorge, chosen from the instances table's
  type (FEAT.224) and the landmark registry's kind and tier; until then FEAT.224's generic icon per type stands.
- **A connotation per type** (the user, 2026-11-10, via the coordinator; later stage): each type's generic model, icon
  and land dressing comes in moods: abandoned, ruined, defiled, burned, flooded, overgrown, worn, intact (a defiled
  temple of the evil priest at the Last Bridge, a burned farm, an abandoned Ent-home, a flooded cellar). The instances
  reading already writes it: `state` on each place (prompt gri-2, indemma-knowledge
  prompts/group-reading-gri-instances-2026-11-11.md; tools/readings_instances_group.py STATES). This stage turns the
  state into looks: a ruined or burned variant of each generic building (broken roof, soot, rubble at the foot), a
  defiled temple (dark stains, toppled statues, bones), an abandoned one (weeds, shut and rotting door), and picks the
  icon's mood. Model wishes go to docs/model-requests.md per type and mood.

## Instances that deserve the Pony recipe (FEAT.224 R1's proposal, for the user)

Chosen by fame (a named place of the books or the game's lore), a single entrance group seen from a road or street,
3-20 rooms of one building, and a building type (inn, temple, tower, hall). Already done: the Prancing Pony (Bree).
Proposed, in order: the Green Dragon (Bywater, space:the-green-dragon); the Inn at the Last Bridge
(space:the-inn-at-the-last-bridge); Elostirion, the White Tower of Emyn Beraid (space:elostirion); the Last Homely
Home (Elrond's house, space:northern-entrance-of-the-last-homely-home); the Tharbad temple (the Sanctuary of the High
Daedeltir and Alkarambar, 12343-12345: an elven temple as the entrance, USER-LOOK 15, today rooms in the world, not a
space); the White Tower (space:stone-walled-corridor-2); the Old Castle (space:the-old-castle); Rushey's inn
(space:rushey); Jasper's Tavern (space:jasper-s-tavern). The user picks; the rest keep FEAT.224's generic building.

## Acceptance

- Each chosen building: one enterable modelled building with its door at the entrance row's side; rooms shown only
  inside; the land levelled under it.
- Ost-in-Edhil is one complex with stacked storeys; the Tharbad temple floors are level on a plinth.
- Icons for ruin, temple, inn, waterfall, bridge, gorge exist and the table/registry chooses them.

## Validation

Contract tests: one height writer per object kind; footprint floor byte-identical; pictures of the Pony, one new
building, Ost-in-Edhil and the Tharbad temple; one release bake.

## Decisions and evidence

From FEAT.228 (its R6, R8, R9, R10) and FEAT.224 R1 (storage-notes/followup/feat224-entrances-plan.md "R1 design").
The type, site and generic representation of every space are FEAT.224's; this record only upgrades named ones.

## Handoff / resume

Updated: 2026-11-10 (Europe/Berlin)
Commit: none
Implemented: nothing
Validation: none
Next action: after FEAT.224 lands; the user picks the Pony-recipe list above
Blockers / unverified: none

## Dependency taken from this record's own text, whole ticket (2026-12-25)

Depends on: FEAT.224

## Closed by the user, 2026-12-25

> Close

Source: in chat to Orga Small, 2026-12-25 (pasted cities and instances list). Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
