---
id: "FEAT.61"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
legacy_id: "FEAT.61"
owner: "unassigned"
user_word: {"quote": "Close", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25 (pasted caves list)", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# FEAT.61 — Dwarven props for the Blue Mountains halls: find or create

## Goal and scope

The Dwarven Halls of the Blue Mountains (space `patch:mume:9349375`) may not draw rustic, timber or ruined prop
models (FEAT.5; `data/props/kit_styles.json`, `MapProps.any_piece()`; the user, 2026-10-07: things there "should be
well, not new, but not ancient and village like"). Where a kind has no other model the halls keep the rustic one
rather than lose the prop (the user, 2026-10-17: "keep them, but build a list for dwarven properties, that we need
to find or create and file a ticket"). This ticket is that list: dwarven models to find (community models, packs
already bought) or to create (Meshy/Tripo, only with the user's yes and the price, per action), so that the kinds
below stop falling back to rustic models in the halls.

Kinds whose every model is rustic, timber or ruined (they fall back to the rustic look in the halls today; the
smithy and landing also have a built shape):

- barrel, pot, urn, trough
- weapon_rack, shackles, training_dummy
- campfire, signpost, clothesline
- fence_run, palisade, vine, pool
- smithy, landing

Kinds that keep at least one model that is allowed but lose variety in the halls (lower priority): altar,
apothecary_shelf, archway, bones, boulder, bush, cairn, candle_stand, cart, chair, chest, column, crate, graves,
herbs, lamp, lumber, mineworks, portcullis, rubble, ruins, sarcophagus, scroll_rack, stone_blocks, well.

Which of these actually occur in the halls' 124 rooms has not been counted; count first (the halls' rooms' items),
then find or make only those that do. A kind with a dwarven appearance (`data/props/rules.json`) already draws it in
dwarven places and needs nothing.

## Acceptance

- Each kind that occurs in the halls draws a model that is not rustic, timber or ruined there, or is explicitly left
  with the user's say.
- New models get a kit entry and provenance; a new kit gets a style in `data/props/kit_styles.json`.

## Validation

`tests/props_smoke.gd` (the halls' ban); a count over the halls' rooms on the real map; the user's look.

## Decisions and evidence

- 2026-10-17, the user: tag whole kits (not each model); keep a prop whose models are all banned rather than lose it;
  list the dwarven props to find or create here. No Meshy credits this month: find first.

## Handoff / resume

Updated: 2026-10-17
Next action: count the kinds that occur in the halls' rooms.

## Closed by the user, 2026-12-25

> Close

Source: in chat to Orga Small, 2026-12-25 (pasted caves list). Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
