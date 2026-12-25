---
id: "FEAT.564"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
user_word: {"quote": "close", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25 (pasted props, figures, light, map, client list)", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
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

Updated: 2026-12-19 CET (agy-ea3b)
Commit: 7b097d5cc0 (feat/564-sound-followups-1219 landed in nobake1219a; previous slice d7da66baed)
Implemented: place beds and reading (slice 1), sound content branch feat/sound-content-1217, and the three review SHOULD follow-ups (guild/FERRY flag gating by room words, neighbour-preposition filtering, map-flag staleness test, room_sounds.json.gz regenerated -72 false positives / 4 reassigned).
Validation: quick_gate --landing PASSED (77 Python modules, 0 failed); review <storage>/reviews/claude/feat-sound-content-1217.md
Next action: recordings for wanted place beds (guild, docks, barracks, graveyard, stable) and the user's listen; optional review NITs (sound_page.gd:39, bed_player/bed_stingers, mob_voices, two smokes) in the review file.
Blockers / unverified: awaits wanted place-bed recordings and user listen.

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

## Slice 2026-12-17 (branch feat/sound-content-1217)

The user, 2026-12-17 (verbatim): "Partly done, work left: ... * Five sound-content features: FEAT.550, 551, 553, 564 and
584. ... COntinue work on thise".

- Wired: MUME's flags as the second source of a place. tools/readings_sound.py reads the map seed's load and mob flags
  (data/map): where the reading and the name give no place, a room indoors with RENT is an inn, with SHOP, FOOD_SHOP,
  WEAPON_SHOP or ARMOUR_SHOP a shop, with STABLE or PET_SHOP a stable, with a guild flag a guild; FERRY anywhere is a
  quay. Outdoor guildmasters and peddlers get no hall. A place left (ruined, abandoned) stays silent. The table's inputs
  carry a hash of the place flags (`place_flags_sha256`), so a flag change shows as a stale table in sound_coverage.
- New places by words and reading kind, after the existing ones so none of them moved: stable, barracks (guardrooms,
  guardhouses), guild, quay (docks, piers, jetties) and graveyard.
- Table regenerated: no room's existing place changed; added are 86 barracks, 58 stables, 46 guilds, 43 quays, 10
  graveyards, 11 inns and 1 shop (the last two by flag, audible now with the installed inn and shop beds).
- Remaining: the stable, barracks, guild, quay and graveyard beds are `wanted` with no file and silent until a take is
  chosen (see [Recordings still needed (2026-12-17)](../../../plan/sound.md#recordings-still-needed-2026-12-17)); the
  user's listen. Rooms with RENT in orc warrens and caves now carry the inn's bed (talk, a hearth, mugs): to be heard.
- Tests: tests/test_readings_sound.py (new places by words, flags only indoors and only as the second source, the seed
  reaching the table).

## State 2026-12-24

Every place bed has a recording the user kept: stable (rebuilt, 68 s, its last 20 s made with a sound model), barracks, guild, graveyard, docks and the older ones. 'dwarf halls are city' (the user, 2026-12-23) is applied. All on main (9035799eb6, d651911cf1, 80d5387e17). Left: the user hears them in the game; then this can close.

## Closed by the user, 2026-12-25

> close

Source: in chat to Orga Small, 2026-12-25 (pasted props, figures, light, map, client list). Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
