---
id: "FEAT.564"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
---

# FEAT.564 — Place ambience: cities and special places sound of what they are (inn, shop, smithy, slave pen, wolf den, hornet nest)
## Goal and scope

The user, 2026-12-08 (verbatim): "Add ticket for the sound system to have embient sounds for the cities and special
places - inn, shop, smithy, slave pen, wolf den, hornet net etc etc"

Parents: [FEAT.454](FEAT.454.md) (the sound concept and data/audio/sound_catalogue.json), [FEAT.530](FEAT.530.md)
(ambience beds by room, small subzone or biome), [FEAT.531](FEAT.531.md) (single sources the room's words name).

Today the beds follow the land (biome, subzone). This adds beds for what a place is:
- cities and towns: street murmur, carts, distant calls, by day and night;
- inns and taverns: talk, mugs, a fire; shops: a quiet room, a bell at the door;
- smithies: hammer on anvil, bellows, quench (the forge point source stays FEAT.531's);
- slave pens: chains, low moans; wolf dens: growls, panting, bones; hornet nests: a buzzing swarm;
- and more of the same kind: stables, temples, guilds, mines, barracks, prisons, docks, graveyards, lairs.

The place kind is read from what the client already knows (room words and name, MUME sector and mob flags, shop and
guild data, the place records the bake writes); a room may carry one place bed, which sits over the land bed and fades
in and out at the place's edge, heard faintly from the next room.

Fact and owner: new: sound.place_bed (which place bed a room plays), one owner in src/runtime/audio/; add the row to
docs/contracts/facts.json in the same branch (`tools/facts.py who`).

## Acceptance

- Walking into a city, an inn, a smithy, a slave pen, a wolf den or a hornet nest plays its own ambience over the land's;
  leaving fades it out.
- The place reading is tested on made words and flags, never on map rooms.
- The Ambience switch and slider govern place beds like the land beds.

## Validation

Rule tests for the place reading; quick_gate once; a listen by the user (sound tickets go to the user's acceptance page).

## Decisions and evidence

- Sounds: reuse the catalogue first; missing recordings are listed for the user before any are made or bought.

## Handoff / resume

Updated: 2026-12-08
Commit: none
Implemented: nothing yet
Validation: none
Next action: refine the place list and its reading with the user's sound plan in FEAT.454
Blockers / unverified: FEAT.530 beds must be in place first
