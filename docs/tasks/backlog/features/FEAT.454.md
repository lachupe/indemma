---
id: "FEAT.454"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
closed: "2026-12-16"
---

# FEAT.454 — Sound: music, ambience, fight and spell sounds on one engine (layers, distance, priority)
## Goal and scope

The game has no audio at all (no AudioStreamPlayer in src/). This ticket is the whole sound concept and its build
order; each step below is its own branch. The user's words, 2026-12-01:
- "how to add a music player, load freyja's mp3 per zone. slowly transition from one to another when leaving and
  reentering the zone (like several tens of seconds?) small music controlls in the upper side of the screen? pause,
  volume? Shall we allow dropping in users mp3s? Not at the beginning at least."
- "which sounds we could add to rooms, but also with a fade-in effect. Fields, mines, forests, dead forests etc And how
  to combine the two. Then, we need some fighting sounds. hit, parry, dodge or swing, damage."
- "For the sounds I guess we can got for basic background based on the terrain or additional room knowledge, plus some
  room effects described. Dripping water also has sound for example, even if it is mentioned and used as visual effect"
- "notifications sounds. Levels up, some effects, drinking, getting spells up & down, casting. Fireball, lightning
  bolt, harm etc etc"
- On spells: "The difference might be - fireball incoming and fireball outgoing or fireball flying somewhere out there.
  I.e. the same sound, but different spatial handling."
- "Also have an idea of sound engine - distance, some effects on top of sounds. Also priority. Ambient is behind, music
  on top, room effects additional. Thats like the base and on top of that fight sounds happen, but they need to land
  sometimes almost together and still be audible - how?"
- "Write a ticket, let fable review the whole concept including coding"

The catalogue: `data/audio/sound_catalogue.json` (113 ids: beds, points, weather, fights, spells, casting, notes,
music), each with its bus, priority, placement, band and where to look first. The census behind the beds and points:
<storage>/ui/sound (convert_readings.py over the room readings: one bed per room, point sounds for 6,835 rooms).
The plan with the libraries and the per-area counts: <storage>/ui/sound-plan.md.

### 1. Layers (bottom to top) and buses

| Layer | Bus | What | Placement | Fades |
|---|---|---|---|---|
| Bed | Ambience | one loop per kind of land (field, forest, dark/dead/elven forest, hills, mountain, snow, marsh, shore, wasteland, ruin, town, indoors, inn, cave, mine, tomb); night swaps birds for crickets/owls; mood colours it | 2D stereo | 4-6 s crossfade when the kind changes |
| Weather | Ambience | rain, storm, wind, snow over the bed (MMapper.Weather.Event); muffled indoors | 2D | 6 s |
| Music | Music | the zone's track (zones pack, 43 tracks, Lewis Buckingham CC BY-SA 4.0) | 2D | 25 s crossfade (setting 10-60 s); back into a zone mid-fade turns back from where it is |
| Points | Ambience | what the room's words describe: water by current, waterfalls, drips, fires, torches, forges, mines, bells, birds, wolves... including what is only drawn as an effect | 3D at the source | by distance, no timer |
| World | Effects | fights, spells, casting | 3D at the figures, or at the listener | none |
| Notify | Notify | level up, effects up/down on you, drink, eat, tell, coins, door | 2D | none |

Level: Ambience lowest, Music over it, Points add to the bed (a loud point lowers its bed), World on top, Notify
always audible. Defaults (proposal): Music -10 dB, Ambience -6 dB, Effects 0, Notify -3 dB; one slider each plus
Master in Settings > Sound; a small music control in the top bar (pause, volume, the track's zone and credit).

### 2. The engine

- **Listener** at the character (an AudioListener3D on the body, turned with the camera), not at the camera: orbiting
  or zooming does not change the mix; left/right follows the view. First person: the same place.
- **Distance**: AudioStreamPlayer3D, inverse-distance attenuation; unit size and max distance per class: fights reach
  the room and a little beyond; a faint point a few metres, a loud one (waterfall) far. A figure in a next room is
  heard through the exit, low-passed.
- **Effects on top** (buses with effects, chosen by where the listener stands): a reverb send per space (cave, hall,
  tomb: long; house: short; outdoors: none); a low-pass for the outside heard from inside, for behind a wall or a closed
  door, under water; ±4-5 % pitch and 3-5 variants per one-shot (AudioStreamRandomizer) so repeats do not machine-gun.
- **Voices and priority**: one SoundEngine owns pools of players; each sound has a priority (catalogue 1-5); when a pool
  is full the lowest-priority, quietest voice is stolen; what involves you outranks your group, which outranks others.
- **Master**: a hard limiter, so a pile-up never clips.

### 3. Sounds that land almost together (the user's "how?")

1. **Follow the animation, not the packet.** MUME sends several blows in one packet; CombatDirector and EntityView
   already queue the reactions so bunched hits play one after another. Each fight sound plays at its blow's impact
   (BodyActions.impact_in()), so the sounds are spread as the pictures are.
2. **Stagger what still coincides**: one-shots asked for in the same 40 ms are queued 30-60 ms apart, the most
   important first (a hit on you before a parry elsewhere).
3. **Merge repeats**: the same sound on the same figure within 50 ms plays once, a little louder.
4. **Different bands**: the set is chosen so that what lands together does not mask: hits low-mid (thud), parries high
   (metal), dodges and misses airy (whoosh), spell families each their own colour (catalogue `band`).
5. **Duck the base**: the Effects bus side-chains a compressor on Music (-6 dB) and Ambience (-3 dB), fast attack,
   ~0.4 s release; in a fight the music also dips slowly (2 s down, 10 s back).
6. **Short and even**: one-shots trimmed to their transient and loudness-matched per class when they are cut.

### 4. Spells: one sound, three placements

One sound per family (fire, lightning, arcane, dark, earth, mind, heal, ward, travel, create, divine, door, other):
a fireball sounds like a fireball whoever casts it. Where it is played says whose it is:
- **Outgoing** (you cast): the release close and centred at you, the family sound at the target.
- **Incoming** (cast on you): the family sound from the caster's side, then a short layer at you: "struck" for a harmful
  spell, "received" for a beneficial one (someone heals you).
- **Out there** (others on others): at the caster and the target, quieter, with the room's reverb; only in sight.
- Casting: your own start a quiet murmur while it is cast; a hostile figure starting a cast, a whisper at it (a
  warning); broken, a fizzle; refused, a dull click.
- Effects on you, by valence (a table of the spells from their help categories: Healing, Defensive, Detection good;
  Offensive bad; the rest by hand): good up rising, good down falling and a little louder (armour, sanctuary wearing
  off), bad up a dissonant sting, bad down relief, refresh a soft sparkle. Effects on others: silent (the group: very
  soft).
- The protocol has it all already: MMapper.Combat.Event cast phases (started/step/done/broken/refused, detail the
  spell), blows with `target` "you", affects up/down/refresh with the actor they are on.

### 5. Code (proposal)

- `src/runtime/audio/`: SoundCatalogue (reads the catalogue), SoundEngine (buses, pools, priority, the stagger queue,
  ducking; one per game), MusicPlayer (two players, the fade state machine), AmbienceDirector (the bed rules over the
  room readings, the points as positional loops placed with the room), FightSounds (hooks on CombatDirector's
  impacts), SpellSounds (valence table, the three placements), NotifySounds.
- The bus layout from code at start (or a committed default_bus_layout.tres): Master > Music, Ambience, Effects,
  Notify, plus the reverb sends.
- Files: OGG Vorbis in a new store pack `sounds` with their licences (CC0 first: Kenney, OpenGameArt; free-for-games:
  Sonniss GDC, Pixabay; Freesound CC0/CC-BY only; generated with Stable Audio Open where nothing fits, kept in keep/).
- Tests guard rules on a fake clock with the dummy audio driver: the fade machine (A to B, back to A mid-fade, no
  area), the bed rule ("a room read as a cave gets the cave bed"), the stagger and merge, voice stealing by priority,
  the spell placement by perspective. Never which room has which sound.

### 6. Order

1. Engine core + zone music (buses, listener, MusicPlayer, top-bar control, Settings > Sound, credit).
2. Fights and notifications (CC0 packs; impacts on the animation; stagger, merge, ducking).
3. Spells and casting (families, placements, valence, effect tones).
4. Beds with night and weather.
5. Points from the readings.
6. Later: players' own mp3s per zone (the user: "Not at the beginning at least").

## Acceptance

- Each step as above, its rules tested headless; the user listens before the next step starts.
- Nothing plays that has no licence recorded; CC BY-SA music credited in About and the release's attribution file.

## Validation

Per step: the step's smokes (dummy driver), quick_gate; a listening check by the user (no recorded goldens).

## Decisions and evidence

- The user, 2026-12-01: music by zone with slow fades, small top controls, no own mp3s at first; beds by terrain plus
  the effects the room words describe (also those only drawn); fight, notification and spell sounds; one spell sound,
  placed by perspective; Freyja is not Lewis (music: Lewis Buckingham; paintings: Freyja); a separate MMapper's own music
  is its user's business ("Mmapper's user will sort it out").
- Open, to ask when each step starts: the fade length (25 s?), music on by default, the fight dip, the CC BY-NC level-up
  sound, whether others' buffs are audible.
- Review: Fable, 2026-12-01 (<storage>/ui/sound-review-fable.md, 13 findings): the layers, the listener at the
  character, voice priority, the limiter and the answer to "almost together" kept; distance, reverb, ducking, spells,
  code layout, files and order changed as in "Review corrections" below (they override sections 1-6 where they differ).

### Review corrections (Fable, 2026-12-01)

- **Impact timing** is the director's schedule, not the animation: CombatBlows.strike() reads impact_in() once
  (src/runtime/world/combat_blows.gd:138, IMPACT_FALLBACK otherwise), so it holds for figures not drawn (first person,
  off-screen). Hooks: answer() for hit/dodge/miss, clang() for parry/block, release() for spells; CombatDirector gets two
  signals, `blow_contact` and `spell_released`. The real pile-up is flush() (a burst catching up): it passes a
  `catching_up` flag and only the most important sound plays. One sound per blow (no swing whoosh before a hit); blow
  weight (blow_weight()) sets volume and pitch, not another id; "hurt" is a layer of the hit on you.
- **Mixing**: the stagger is capped at about 80 ms, then the sound is dropped or merged; about -3 dB per extra voice of
  a class; per-class voice caps; a cooldown and instance limit per id; priority computed at play time (base +
  involvement - distance). A limiter on the World bus as well as Master. HDR audio is not needed.
- **Ducking in code**, by the fight state (one owner sets each bus to slider + duck), not a sidechain compressor: a
  per-hit sidechain pumps the music, depends on bus order and cannot be tested headless.
- **Reverb**: no sends and no Area3D (one send per bus; Area3D reverb needs physics shapes the game has not got). Each
  voice is put on a bus chosen at play time: World, WorldRoom, WorldHall, WorldCave, WorldMuffled. Every 3D player gets
  max_db 0 and a max_distance. Fights all happen in the listener's room, so "heard from the next room" applies to
  points only.
- **Spells**: the protocol does not carry what section 4 assumed: the player's own `done` names no spell, others'
  `done` names no target, others' `started` names neither. Rules that fit: `cast.release` at the caster on `done`; the
  family sound once per cast, on the hit line for the attack spells, else on `done`; one travelling emitter from caster
  to target replaces the three-way branch (outgoing, incoming and out there follow from the geometry). Valence is a
  table over the ~26 affect details, shared with the HUD's good/harmful split (src/runtime/hud/character_effects.gd:117),
  not over 83 spells.
- **Points**: looped water and the like play one voice per id at the nearest source (3,012 stream rooms would phase
  otherwise); birds, wolves, bells and the like are random one-shots round the listener; a pool of about 8 players, never
  one per room. The bed and points per room are baked (steps 4-5 are a coordinator's package); a bed is chosen by the
  majority of the room and its neighbours.
- **Code**: src/runtime/audio/ maps to the features layer (tests/architecture_layers.txt); lower layers reach it by
  signals only; the engine is a typed `Contexts.UiContext.sound` (as fight_hooks.gd); a pure SoundMix and MusicFade (time
  passed in) apart from the SoundEngine node; two ratchets from the first commit: AudioStreamPlayer creation and
  AudioServer writes only inside src/runtime/audio/; buses made from code, idempotently.
- **Files**: the zones pack ships `*.mp3.import`, so AudioStreamMP3.load_from_file() fails in an export: load() as
  ZoneBook does (src/runtime/map/zone_book.gd:95-108) and set loop in code; fades on volume_linear with an equal-power
  curve; one-shots WAV mono, loops OGG; the CC BY-SA tracks are not re-encoded. Sonniss and Pixabay files only inside
  the game's pack, never in a public repository.
- **Section 1**: MMapper.Weather.Event has no rain or wind kind: rain, storm and snow come from WeatherState.sky, the
  indoor muffle from `exposed` (src/runtime/session/weather_state.gd:46-48); wind has no live source. The music's area
  from the map (catalogue.field(id, "area"), as zone_preload.gd:75), not zone_scout.gd. Doors are world sounds.
- **Also**: settings stored like the graphics settings; an optional mute on focus loss (default off); every notify
  sound has something to see (catalogue `visual`); burst protection at login and on `look`.
- **Tests**: rules only (SoundMix, MusicFade, the bed rule, stagger/merge/caps, the emitter path), none on playback
  state; out of the wall-clock tier (combat_timing_smoke is nightly for that reason).
- **Order, changed**: first a thin slice through the whole engine, not the music: SoundCatalogue, SoundMix, SoundEngine
  (buses, a pool of 12 3D players, the listener), the layer line, the two ratchets, the context member; the two
  CombatDirector signals and FightSounds; hit, parry and miss from the Kenney CC0 packs in keep/audio-libraries; the rule
  tests; a tool that replays a recorded fight through OfflineLink.feed() so the user can listen without the character.
  Then music, the rest of the fights and notifications, spells, beds, points.

## Refinement 2026-12-06 (the user's order)

The user, 2026-12-06 (verbatim): "Take over the big sound and music topic. Start with simple refinement, then fable
review, then introduction of the basic sound system,  setting entry, shortcut settings over minimap (mute, music on&off,
ambient on or off, volume) Then add music by freya, then ambient sounds of the room or small subzone or biome, then add
sound effect described by the room desc or obvious from descirption. Then add additional sounds in combat and outside:
* direct tell in case of idle * damage, heavy damage * swings, hits, casting, spells landing, damage on others. Do this
as directional sound. Sounds have sources, esp in fps"

The order the user gave replaces "Order, changed" of the 2026-12-01 review (an engine slice with fight sounds first):
1. [FEAT.528](FEAT.528.md) engine, Settings > Sound, the sound strip over the minimap (mute, music on/off, ambience
   on/off, volume).
2. [FEAT.529](FEAT.529.md) zone music (the zones pack's tracks: Lewis Buckingham's music; the paintings are Freyja's).
3. [FEAT.530](FEAT.530.md) beds by room, small subzone or biome, with night and weather.
4. [FEAT.531](FEAT.531.md) sounds the room's words name or make obvious, from their sources.
5. [FEAT.532](FEAT.532.md) fight and world sounds from their sources: a tell while idle, damage and heavy damage,
   swings, hits, casting, spells landing, blows on others; directional, also in first person.

Changed against the 2026-12-01 review: the user asks for "swings" as their own sounds (the review had one sound per
blow, no swing before a hit), and for a tell sound while idle. Everything is directional from its source ("Sounds have
sources, esp in fps"). A second Fable review of this refinement against the code follows before step 1.

### Review 2026-12-06 (Fable, second): decisions on its open questions

Decided by the Sound session (Cities) on the review's recommendations, the user may overturn any:
- Q1 "over minimap" is the row above the minimap (the glyph row), the volume a glyph with a small slider.
- Q2 music on at the first start: Master 70 %, Music 50 %.
- Q3 "idle" for the tell sound: the window not focused, or no key, click or sent line for 60 s; a Settings row lets
  the player choose idle, always or never.
- Q4 while peeking (Alt), the listener follows the ghost's eyes; music and bed stay with the body's room.
- Q5 (132 MB more per release for the music) goes to the user before FEAT.529 lands.

The review: <storage>/ui/sound-review-fable-2.md (verdicts per step in FEAT.528-532). No step needs a coordinator bake.

## The sound plan, 2026-12-06 (the user: "Make sure to write it all down, great ideas")

Every step and idea of the sound topic, in order. Done = landed on main.

| # | Ticket | What | State |
|---|---|---|---|
| 1 | FEAT.528 | Engine, buses, listener, Settings > Sound, strip over the minimap | done; next slice: strip = mute + one panel (ADR 0276) |
| 2 | FEAT.529 | Zone music by Freyja (Lewis Buckingham, CC BY-SA 4.0, alpha only: ADR 0274) | done |
| 3 | FEAT.530 | Ambience beds: room > subzone > terrain, night and weather | done; recut short loops (Fable review 4 P7) |
| 4 | FEAT.531 | Room-word sounds in 3D (water, drips, fire, forge, bells...) | built; Fable review 4 distance fixes P1-P6 in the branch |
| 5 | FEAT.535 | `#audio` commands; effects and notify mutes | built with FEAT.531 |
| 6 | FEAT.532 | Fight and spell sounds: ShotVoices pool, SoundCues, blows, then spells by Fable's 14 groups x 6 voices | waits on FEAT.542 (spell voices) |
| 7 | FEAT.551 | Mob voices by race: notice, attack, hurt, death, idle, special attacks | after FEAT.532's blows |
| 8 | FEAT.550 | Action sounds: footsteps by ground, water, riding; items and shop; doors; character moments; UI | after FEAT.532 |
| 9 | FEAT.552 | Room acoustics: halls, caves, stairwells, small rooms, forest, open land | with FEAT.550's footsteps |
| 10 | FEAT.544 | Player sounds and music: a folder overriding catalogue sounds by name, own music, new ids | after FEAT.532 |
| 11 | FEAT.541 | `#event` rules on typed events (client track, Spells and skills, ADR 0277) | after FEAT.457 slice 3 and FEAT.545 |
| 12 | FEAT.546 | `#sound {PATTERN} {ID}` rule in the one line-rule store (ADR 0277) | client track |

Follow-ups and open points:
- Fable review 4 (<storage>/ui/sound-review-fable-4.md): P5 the ear stays at the body; P8 a zone with no track is
  silence; P9 music and file loading off the main thread; P10 gain staging and a mix state (ducking for fights and loud
  points); P11-P13 calls' first wait, pitch and variants, `#audio play` on the pool.
- Files: the user picks by candidate pages (<storage>/ui/sound/compare-gaps/compare.html for the beds' gaps;
  <storage>/ui/sound/candidates/candidates.html for notices, fight and casting); Freesound CC0 with the user's key, the
  kept CC0 library, Sonniss or AI-made sounds if the user asks.
- Ideas the user named, all in the tickets above: picking items, buying, mending, dialogs, walking and swimming, classic
  RPG sounds (FEAT.550); mobs when hit, attacked, damaged and in special attacks (FEAT.551); footsteps in halls with
  echo (FEAT.552); the player's own music and sounds (FEAT.544); your own scream falling into a deathtrap, Wilhelm-style
  (FEAT.550; the real Wilhelm scream only from the player's own folder, FEAT.544).

## Handoff / resume

Updated: 2026-12-01 CET
Commit: branch docs/sound-concept
Implemented: the concept, the catalogue (data/audio/sound_catalogue.json, 118 ids) and Fable's review folded in; no code
Validation: text only
Next action: step 1, the engine slice with fight sounds (Review corrections, "Order, changed")
Blockers / unverified: no sound fetched yet besides the libraries in keep/audio-libraries (Kenney x5, OpenGameArt 18 CC0) and 8 Stable Audio Open trials not yet listened to

### Slice 2026-12-06: refinement

The Sound session took the topic (the user, 2026-12-06). The user's order recorded above as FEAT.528-532, one per step.
Next: Fable reviews the refinement against the code, then FEAT.528.

### Slice 2026-12-06: second Fable review folded into FEAT.528-532; Q1-Q4 decided, Q5 to the user. Next: FEAT.528.

### Closed 2026-12-16
The user, 2026-12-16: "Aren't this two long done?" Every step is on main: FEAT.528 (engine, e3cb6bf273), FEAT.529-532 and FEAT.552 done; the sound popover over the minimap (ADR 0276) landed in d43240ca45 (2026-12-13); the 12-15 sound fixes (FIX.1166 and others) landed. Music credits are in NOTICE.md and data/asset-provenance.json.
