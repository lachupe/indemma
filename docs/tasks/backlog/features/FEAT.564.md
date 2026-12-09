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

## Built, slice 1 (2026-12-09, branch feat/place-ambience-564)

- Ten place beds, `place.*` in the catalogue, files `assets/sounds/places/` (layered CC0 loops of 20-40 s, -32 LUFS):
  street, inn, shop, smithy, kitchen, camp (a lit fire), temple, pen (prison, slave pen), den, nest (hive).
- Which room: `places` in data/audio/room_sounds.json.gz, written by tools/readings_sound.py `place_of` from the
  reading's place kind and the words of the room's name: 797 rooms (street 290, den 140, inn 84, shop 78, kitchen 56,
  pen 47, temple 45, smithy 26, camp 23, nest 8).
- Runtime: PlaceBed.heard (fact sound.place_bed): the room's own place whole, a place one known exit away at three
  tenths; BedPlayer's Place layer on the Ambience bus, 3 s fade, glides between the two shares; `night_db` makes
  street, inn, shop, smithy and kitchen quieter in the dark.
- Fable's decisions (the user away): a place the name or reading calls abandoned, ruined, old or forsaken is silent;
  a bare "Pen" (pig, warg) is no prison; spider lairs get no growls; a camp sounds only where a prop is a lit fire;
  the faint forge and tavern points that every smithy and inn got from its kind are gone (the bed is that sound now),
  the forge point where the room's words name a forge stays.
- Files were chosen by their authors' descriptions and by measurement, not heard by Fable; the user's listen:
  https://claude.ai/artifact/VyGLHuhUg5A9SpWTRD6krd
- Left: stables (no CC0 horse snorts found), an organ or sung chant for temples (now low voices), a true bee swarm
  (now flies), guild halls, barracks, docks, graveyards; MUME shop and guild flags as a second source of the kind;
  a place bed heard through a closed door as loudly as through an open one.

- The user's listen, 2026-12-09 (verbatim): "street is probably too crowded / inn may be ok / temples is too much singing.
  most temples we are ever in are broken, ruined etc. No singing. Ambient sounds should be a bit more subtle / pen too /
  den is okay i guess / nest - too much noise, too loud". Done: the street's murmur is far and thin under steps, a door
  and a creak; the temple is a hollow draught with no voices; the pen is tired breath and two chains, no groan; the nest
  is two low fly loops; every place bed plays 3 to 10 dB lower (gain_db in the catalogue: nest -10, temple -8, pen -7,
  street -6, the rest -3 or -4).

### Merge with the group points (2026-12-09)

After the merge with the bake package the room sounds table holds group points and places side by side. No group row
changed: the groups still name a tavern or a forge where their words do (pt.tavern 33, pt.forge 8), and those points
play on top of a place bed. The user on the group sounds, 2026-12-09 (to the Tools session): "Yours sound more
unportant, they probably have to come in top".

What is gone is the per-room point a room got for being an inn or a smithy by its kind (89 rows: pt.tavern 76, pt.forge
13): the place bed is that sound now. 72 of those rooms carry the bed; 17 carry none, nearly all of them left places
(Ruined Inn, Abandoned Tavern, Forsaken Inn, Ruined Smithy, Abandoned Forge), which are silent on purpose.

The user gave the group points to this track, 2026-12-09 (to the Tools session): "Hand this dats and wish to sound
session". Owned here from now on: GROUPS, group_points(), the group loop of table() in tools/readings_sound.py and the
rows they write; the Tools session keeps the input (the group readings) and says first if its shape changes.

### After the wide package's architecture review (2026-12-10)

Six rooms carried both the point pt.forge (their words state a forge heard) and the place bed place.smithy: the forge
twice. One decider now, in the table's writer: a room whose words state the same sound as a point keeps the point and
gets no place bed (SAME_SOUND in tools/readings_sound.py; smithy and forge, inn and tavern). Fable's decision, after
the user's word on the stated sounds ("Yours sound more unportant, they probably have to come in top"). The registry's
sound.action row is split into sound.step, sound.ui and sound.skill, each with its own owner; FightSounds' voice of
the player's character is own_voice(), so voice_of() names the mob voice's owner alone.
