# Sound review and work queue

[Sound goal](goals.md) · 15 December 2026 · FEAT.454 sound concept

> Review our sound system design. Check how the sounds are integrated into the world. How the system is built.
> How the sounds are designed and inserted into the combat system, UI, spellcasting.
> Are there any gaps, problems, maintenance issues?
> Is the system robust enough? Shall there be some architectural fixes?

> Please, append all the findings to the sound goal track, make sure to read fresh agents.md again and use latest versions of tools. Ask orga session or coordinator

> And then start fixing & implementing

**Keep the engine.** Exploration and simple fights have a working audio path. Correct player roles,
protect notifications and make asset resolution reliable before expanding the library. Keep event
interpretation with its domain and use one playback policy. The proposals below are review recommendations.
The measurements describe the pre-fix client at `d6cc41207c`. The relevant audio, data and combat paths
match `1077bc3bf4`. Checks used synthetic events, headless Godot and local packs. Live play and listening remain open.

## Topic acceptance

- Match audible actions to typed events. Keep a remote caster directional and a hit on the player personal.
- Preserve the listener's master volume and mute. Tell alerts follow notification settings through combat and spell effects.
- A cancelled, failed or replayed action leaves no stray sound. Disconnect restores the current mix immediately.
- Check direction, timing and loudness by ear on the listening route below. Automated routing checks cover the event path only.

## Work queue

| Record | Scope and first proof |
|---|---|
| [FIX.1158 · Player roles](../tasks/backlog/fixes/FIX.1158.md) | Replay a fireball through the combat feed and inspect carrier and impact voices. |
| [FIX.1159 · Voice admission](../tasks/backlog/fixes/FIX.1159.md) | Keep tells and alerts audible under pool pressure, including muted effects. |
| [FIX.1160 · Reaction routing](../tasks/backlog/fixes/FIX.1160.md) | Connect FEAT.456 line verdicts to a single notification decision. |
| [FIX.1161 · Spell outcomes and reset](../tasks/backlog/fixes/FIX.1161.md) | Follow up FEAT.581 spell touches with successful, resisted and interrupted events and disconnect. |
| [FIX.1162 · Asset resolution](../tasks/backlog/fixes/FIX.1162.md) | Complete every playback request, including missing assets, and bound commands. |
| [FIX.1163 · World direction](../tasks/backlog/fixes/FIX.1163.md) | Keep authored bearings, align room hearing, distance, streaming and reverb. |
| [FIX.1164 · Scheduled playback](../tasks/backlog/fixes/FIX.1164.md) | Cancel before start, expire on time and reset cooldowns. |
| [FIX.1165 · Test ownership](../tasks/backlog/fixes/FIX.1165.md) | Free listeners before captured context and check engine logs. |
| [FIX.1166 · Pack coverage and mix](../tasks/backlog/fixes/FIX.1166.md) | Installed audit and offline measurements complete. Listen to the saved stereo route before tuning. |

Existing work continues under FEAT.528 (strip, ADR 0276), FEAT.550 (actions, doors, levels, death and UI),
FEAT.564 (place loops and point duplication), FEAT.553 (stingers, weather, seasons and switches),
FEAT.551 (more mob voices), FEAT.584 (skills and crossbow release) and FEAT.544 (personal overrides).
Prioritise indoor, fire and rustling coverage with the pack report. Keep earlier closures and the user's
in-game listening pass. Credited recordings for gaps such as owl, frogs, stables and town bells remain
an open choice. Freyja approved her music per the user on 9 December. Verify bburns' approval in the issue
and retain ADR 0274's alpha boundary pending the release decision.

## How a sound reaches the player

| Area | How it works | What to keep |
|---|---|---|
| World | `tools/readings_sound.py` compiles the room readings. `BedChoice` picks the room, a two-thirds consensus in its space, terrain, then a default. `BedPlayer` adjusts for indoors, day, night, weather and activity. `MusicPlayer` follows the body's zone and remembers playback positions. | Deterministic room data, separate music and ambience, and reversible fades. |
| Direction | `SoundEngine.ear` follows the first-person camera or the figure at head height with camera yaw. `PointSounds` finds visible marked objects and areas described by the room data. It keeps six nearby loops and two intermittent calls. | The nearest point on a river or other extended source is a good approximation. It avoids putting every sound at the room centre. |
| Combat | `CombatDirector` signals wind-up and contact. `FightSounds` uses weapon class, severity, defence and player involvement. An incoming hit is placed toward the attacker, with an additional centred bodily sound. The HP fallback suppresses recent blows and a backlog collapses to one contact. | Timing tied to combat animation, with quieter bystanders and prioritised player feedback. |
| Skills and movement | `SkillSounds` follows typed bash, backstab, rescue, flee, ranged preparation and skill events. `StepSounds` follows animation phase, terrain, mounts, swimming and sneak. | Separate bow draw and crossbow load. Feet vary by surface. Most hooves use one common set except wading. |
| Magic | `FxPlayer.sounded` runs even with graphics off. `CasterVoice` supplies six voice categories. `Spells` assigns 73 spell names to 14 sound groups. Five names override the group. Pitch and gain convey size and strain. A carried spell gets a shared landing sound. | One cue timeline and separate facts for identity and voice. The named dispel-evil choir is a good example of an exception in data. |
| Interface | `UiSounds` watches buttons, tabs, window visibility and critical notices. `NotifySounds` handles tells and group tells with a focus and idle policy. The strip, settings and `#audio` share `SoundSettings`. | Common settings and one HUD watch. Clicks and notifications use Notify and stay out of room reverb. |
| Mix | Master, Music, Ambience, World (Effects), Notify, and a filtered ambience path for weather under roofs. A World reverb changes by room class. Master has a limiter. `ShotVoices` caps simultaneous one-shots at eight positioned and four centred voices. | Bounded playback, explicit buses and scoped effects. |

## Playback failures

### 1. Incoming spells lose direction and their personal impact
**Reproduced through the combat feed.** A visible orc cast a fireball at the player. The cue had the orc's coordinates, but `spell.fire` was unpositioned at 0 dB adjustment. Only `spell.land.struck` followed. The additional `spell.land.received` never played.

`src/runtime/world/combat_blows.gd:155–159` and `fx_player.gd:202,353–354` mark either participant as “yours”. `src/runtime/audio/spell_sounds.gd:89–119` interprets that as the caster and excludes it when computing whether the player was hit. `tests/spell_shots_smoke.gd:76–97` constructs an incoming case with the flag false, a combination the real player-target path does not send.

Give the cue separate caster-is-player and target-is-player facts, preserving unknowns. Derive visual priority separately. Pass the original roles even when a figure disappears. Test player → opponent, opponent → player, third party, self and unseen casters through the feed, checking actual sound IDs, gain and placement with graphics on and off.

### 2. Effects can crowd out notifications even when muted
**Reproduced with four centred effects.** With Effects off and Notifications on, hurt, scream, spell impact and spell fire occupied the four centred slots. A tell at its shipped rank was rejected. `ShotVoices.play` checks the per-ID cap and cooldown before priority, chooses a slot before distance gain, and never checks bus mute. An out-of-range sound can also take a slot. The same ID's bystanders can fill its cap before the player's hit is considered.

Reserve capacity for tells and critical alerts within the existing budget. Reject inaudible requests before they consume slots or cooldowns, and release muted effects when a channel changes. Let priority replace a less important instance of the same sound. Keep UI clicks expendable. Exercise this with a full pool and verify a single notification reaches Notify.

Sources · `src/runtime/audio/shot_voices.gd:139–181`, `sound_mix.gd:31–40`, `notify_sounds.gd:40–48`.

### 3. Player reaction sounds stop at the log
**Confirmed in the line engine and by tracing consumers.** `#reaction comm.tell sound=ui.alert` produces the requested verdict. `ImportantLog.add_line` keeps the verdict and uses style and priority. The client never routes its sound to playback. Direct tells arrive separately through `remember_teller`. Setting a reaction sound to off cannot suppress that route. Explicit `#audio` commands, including those in an action, have a working separate path.

Resolve each incoming notification once. Represent “inherit”, “silent” and “use this ID” distinctly across the native bridge. Apply bus rules and the tell policy once. Correlate duplicate representations of the same tell, so a custom sound replaces the default. Test overrides, silence, two different rapid tells, duplicate messages and history redraw.

Sources · `native/mumecore_godot/src/line_engine_node.cpp:68,98`, `src/runtime/hud/input_profile.gd:602`, `src/runtime/session/important_log.gd:50–73`, `src/runtime/app/session_controller.gd:634–644,792–802`.

### 4. A spell can have a recipe and no path to trigger it
**Reproduced for completed casts.** Darkness and hold each emitted gather, ended and release, with zero mix changes. `SpellSounds` applies touches only on impact. The documented damaging spell list includes black breath. The normal damage and affect lists omit darkness and hold. Darkness state also arrives through `Event.Darkness` in `WeatherState`. A separate impact event could cause a touch, but none is established for these ordinary casts. The 73 spell rows describe identity. Playback still needs proof per event.

**Follow-up for FIX.1161 (spell outcomes and reset).** The gameplay channels now pass through a Game bus.
Notifications go directly to Master, sharing its volume and limiter. The filter opens and all spell volume
changes end on disconnect. Only a matching impact starts a mix change, once per active cue serial.

| Spell | Confirmation | Coverage |
|---|---|---|
| Black breath | A confirmed hit opens a carrier. Its impact starts the two-second music and ambience dip. | The shared parser emits the hit for the player's exhalation. Replayed without a target. |
| Darkness | An explicit darkness effect taking hold would filter the game for two seconds. | Synthetic effect only. World darkness reports the state of Arda and cannot confirm this spell. |
| Hold | An explicit hold effect taking hold would quiet the game after the clicks. | Synthetic effect only. Paralysis alone does not identify its cause. |

The last two need verified MUME success lines and typed events in the shared parser. Do not infer success from
an utterance, the next prompt, a refresh or an interruption. See the [outcome replay](../tasks/backlog/fixes/FIX.1161.md).

**Missed darkness casts, 15 December 2026.** A character can enter an already dark area without
hearing the spell. `Char.Vitals.light` supplies the prompt symbol. Use `o` for current room darkness,
including on arrival, while keeping the spell sound silent without a confirmed impact. The glyph
does not identify the cause, origin, range or remaining duration. An update without a light field
adds no evidence. See [FEAT.117, local darkness and late arrival](../tasks/backlog/features/FEAT.117.md#local-darkness-when-the-cast-was-missed)
for the approximate 3×3 observation, variable reach, nighttime uncertainty and visual checks.

Sources · `src/runtime/world/combat_director.gd:111–113,722–731`, `combat_states.gd:379–388`, `src/runtime/session/combat_feed.gd:113–117,231–237`, `weather_state.gd:42–43`, `src/runtime/audio/spell_sounds.gd:121–137`, `data/audio/spell_touches.json`.

### 5. A missing resource can appear to play forever
**Reproduced before FIX.1162 (asset resolution).** `music.zone` lists the literal “zones pack” as a file. `#audio loop music.zone` reports success but holds a pending player with no stream. Normal area music uses `ZoneBook` and is unaffected. `KitLoad.late` returns without calling back for absent files. A missing intermittent call can therefore occupy one of two slots indefinitely. Command loops are capped at four, while repeated one-shot commands have no cap and failed requests never finish.

**FIX.1162 · Missing recordings and playback limits.** The catalogue identifies automatic zone music separately. Commands distinguish silence, unavailable files and pending playback. Each command pool has four places including loads in progress. A full pool refuses the next request. Commands, ambient loops, point sounds and game shots share the same completion and cancellation rules. The engine warns once per failed ID.

A second reproduction put six missing loops closer than one real sound. All six held their ranking for three consecutive selections and the seventh never played. Point sounds now check recordings before ranking. The same probe played the seventh sound in all three selections. Automated tests also cover an installed fallback, restoration after a fade, both call slots, an invalid file, a refused threaded read, late completion after stop and a zone change through a missing track. A missing storm recording falls back to rain both outdoors and through the muffled indoor bus.

Sources · `data/audio/sound_catalogue.json:2014–2021`, `src/runtime/audio/command_voices.gd:19–45`, `point_sounds.gd:301–313,400–426`, `src/runtime/render/kit_load.gd:108–110`.

## World coverage and sound design

A recording may be usable by several IDs. The 207 catalogue IDs include planned sounds, fallbacks and one dynamic zone entry. All 110 explicit event keys resolve to files. All 271 unique Ogg paths have a file, an import descriptor and a build recipe. The checked-in room table's input hashes match the room and group readings. The gap is between what is authored, what can resolve, and which events are actually raised.

| Measured from the shipped tables | Implication |
|---|---|
| 3,336 of 30,001 explicit base assignments lack a playable loop | 3,276 use `bed.indoors` and 60 use `bed.inn`, which falls back to the same silent ID. Some inns have a separate activity layer. |
| 1,901 of 11,920 point references lack a recording or usable fallback (15.9%) | Rustling (879), echoes (373), and voices (247) account for 1,499 of them. Decide which need sound, which intentionally stay quiet and which are already conveyed by reverb. |
| 2,717 room keys have no playable direct base, place or point assignment | This is table coverage. Nearby sources, visible props, weather, music and events can still sound. |
| Three of seven scene marker types currently resolve to silence | Fire, torches and leaves. Torches fall back to fire. The test substitutes a drips file for fire, so it only proves placement. |
| 53 playable call references have an explicit side | `PointSounds.written` collapses those to ID and scale. `call_place` randomises the bearing around the ear. A bell with a known direction can play from the other side. |
| 781 activity assignments cover ten kinds of place | A smithy is a centred loop, including next door at 30% gain. A specifically authored forge point can be directional. Closed doors do not change this transmission. |

**First content pass.** Make a subtle indoor tone available and reuse the hearth recording already present in the camp and inn recipes for a mono fire source. Prevent double playback where fire is mixed into a place loop. Prioritise rustling by coverage. Keep the specific sound of an action separate from the occasional door or coin already baked into a street or shop loop. Door interactions, the level-up cue, dedicated player death and thunder lack functioning dedicated rows. Storm falls back to rain. Snow weather lacks a loop, though the snowy landscape has one. Several old `fight.*` placeholders have working `skill.*` equivalents. Exclude superseded entries when counting gaps.

**Spatial findings before FIX.1163.** Keep random bearings for diffuse ambience. Carry the room and side through for localisable calls. Give physical sources a shared audibility query using known exits, actual door state, floor and distance. Today marked nodes can pass through the same-frame, same-storey shortcut even without an exit path. Written sources use up to two exits. `PlaceBed.heard` picks the first known neighbouring place in sorted direction order. Start with one closed door between a listener and a smithy. Test from both sides in first and third person. Full acoustic simulation can wait.

**Timing and consistency before FIX.1163.** The listener can move to a peeking ghost while environmental selection continues to use the body. Zone music deliberately stays with the body. Define what the ghost should hear for nearby points and reverb. `RoomAcoustics` falls back to open sky when a view has not streamed in, then caches the result by room ID. Prefer `BakedRooms.sky` for the stable room fact and invalidate on map changes. `PointSounds` adjusts gain and filtering as the listener moves. `ShotVoices` calculates gain once and does not apply the same distance filter. Share the distance calculation, including the treatment of an out-of-range start.

**FIX.1163 · Spatial sound.** [ADR 0380](../adr/0380-local-sound-and-reverb-follow-the-listener-through-known-open-exits.md) records the hearing rule. Drawn and written sources now follow known open exits. Place ambience uses the nearest reachable neighbour. A shut door stops the next room's sound after its fade. The compiler still excludes the corresponding place bed where the words give a specific point. Named calls keep their room and side. Diffuse calls keep their random bearings.

Local ambience and World reverb follow the peeking ghost. Music follows the body's zone. Baked sky determines the room echo before the view appears. Placed shots and points share distance gain and filtering during movement. Check direction and fade balance by ear on the listening route below.

Sources · `src/runtime/audio/point_sounds.gd:154–185,197–223,340–382,414–426`, `place_bed.gd:26–39`, `room_acoustics.gd:56–67,87–97`, `src/runtime/core/sound_marks.gd`, `tools/readings_sound.py:302–345`, `tests/point_sounds_smoke.gd:7–8`.

## What to listen for

Integrated loudness measured with the project's FFmpeg EBU R128 helper gave the following results. The 12 base and weather files measured −32.2 to −32.0 LUFS, the ten activity files −32.3 to −32.0 LUFS, and the 43 zone tracks −17.9 to −14.3 LUFS. Their medians were −32.1, −32.1 and −14.3 LUFS respectively. The squared slider curve applies −12.0 dB to music at 50% and −8.9 dB to ambience at 60%. This gives roughly 14.6 dB difference between a median music track and a single full-strength base loop. Master scales both equally. Place-specific trims lower the activity layer further.

That is a potential masking problem. The estimate comes from individual files. The offline measurement follows below. Listening remains open. The effects pipeline uses different peak ceilings for each family and pitch variation for repeated sounds. Peak consistency does not guarantee equal perceived loudness. The street, shop and inn loops contain recognisable events at fixed offsets and repeat every 24 seconds.

Use a short offline listening route before changing defaults. Compare a quiet field with music on and off, a turn beside water, a street to a smithy through a door, and a cave fight with a tell and incoming spell. Stay in the same shop for several loops. Check direction, speech-like cues, repetitive transients and whether the background masks footsteps. If music dominates, try a music trim first and preserve player settings. Move conspicuous recurring events into the existing occasional sound scheduler where repetition is distracting.

### FIX.1166 · Installed pack and offline mix, 15 December 2026

Run `python3 tools/sound_coverage.py` from an imported checkout with the sounds and zones packs installed. The JSON report groups catalogue IDs by what Godot can actually load. An unavailable take fails the audit even if a different take or fallback plays. It checks release membership, pack licence files, catalogue metadata, recipe sources, import descriptors, source and imported checksums, and stream length. It compares the compiled table with its readings when present. It does not rebuild the recordings or establish rights. [ADR 0274](../adr/0274-the-zone-music-ships-under-cc-by-sa-4-0-in-the-base-release-while-alph.md) still limits music distribution to alpha.

The installed packs passed for 271 referenced Ogg files and 43 zone tracks. Of 207 IDs, 153 played directly, 12 used a fallback, 36 remain planned, three have skill replacements, two are deliberately silent, one selects music dynamically and none lacked a promised recording. The replacements are bash, backstab and flee. A miss already has its swing and hunger would repeat every tick. Neither needs another cue by default. All 110 explicit event keys, 21 bed stinger references and 781 place assignments reached recordings. This measures file availability, not event delivery.

**Outside the catalogue.** The checkout also contained 26 Ogg files with no current recipe or catalogue reference. They include 14 voice, nine spell, two mob and one skill take. The [earlier selection](../tasks/backlog/features/FEAT.532.md) explicitly retired force 3 and travel 2 and 3. The audit lists these files separately. Do not reconnect them or infer that every install includes them. Any store cleanup needs a comparison with the release contents first.

The earlier assignment gaps remain. Of 11,920 points, 9,866 play directly, 153 use fallbacks and 1,901 await content. Rustling, echoes and voices account for 1,499 of the latter. Of 30,001 base assignments, 25,184 play directly, 1,481 use fallbacks and 3,336 await indoor or inn tone. The 2,717 room keys without a playable assignment can still have other sound. These counts describe the checked table only.

**Replay.** Add `--route EMPTY_FOLDER` to the command above with FFmpeg installed. Allow about three minutes. Keep the output local. Listen to `Master.wav` in stereo, then compare the four channel WAVs. The report gives the time windows in seconds and each window's integrated LUFS and true peak in dBTP. A null result means digital silence. These are simultaneous measurements on Godot's audio buses after effects and their own volume settings. Only Master includes the master volume. The route uses made rooms, the shipped terrain table and recordings, default nonpersistent settings, a fixed random seed and a direct start of the Bree track at full fade gain. It exercises the mixer without a live character or a music crossfade.

| Seconds | Listen for | Measured on the offline route |
|---|---|---|
| 0–12 | Field alone, then music from 6 s | Master went from −48.3 to −37.0 LUFS. In the music window the track exceeded ambience by 11.8 LU. |
| 12–16 | Eight grass steps | Music −33.5, World −49.5 LUFS. Individual half-second steps ranged from −50.4 to −48.3 LUFS. Check whether the attack survives the music. |
| 16–24 | Turn halfway beside running water | Ambience channel RMS favoured the right by 5.2 dB before the turn and the left by 5.1 dB after. |
| 24–48 | Street, closed door, open at 38 s, walk in at 43 s | Ambience settled to silence behind the shut door, then −56.1 LUFS next door and −42.3 inside. The music was 30.8 LU above the adjacent smithy. |
| 48–62 | Cave fight, three incoming spells, tell at the second impact | In the tell window Notify was −34.9 and World −22.6 LUFS. The tell reaches the mix. Check whether it stands out. |
| 62–139 | Shop with music stopped | Three settled 24 s cycles each measured −51.1 LUFS on Master with −28.9 dBTP. Mono waveform correlation exceeded 0.999 across cycles. The strongest transient recurred near 78.6, 102.6 and 126.6 s. |
| 139–153 | Return to the field, then a forced bird stinger at 145 s | Master measured −44.6 LUFS in the bird window. The probe forces the scheduled call due to isolate its level. |

The full route measured −32.9 LUFS with a −16.3 dBTP maximum. This one route showed room for peaks and potential masking at default settings. It cannot establish how the balance sounds across tracks or how distracting a repeating latch is. **Listening by ear remains open.** Keep player settings and defaults unchanged until that check. FEAT.553 owns ambient calls and FEAT.564 owns the place recordings. Keep any later changes to repeating details coordinated with both.

## Recordings still needed (2026-12-17)

The content slice of 17 December (branch `feat/sound-content-1217`) wired what the installed sounds pack already holds
for FEAT.550, 551, 553, 564 and 584. No audio was made or cut for it. The sounds below have no take in the installed
pack. Each is named by the catalogue id it has or will have. Ids already in the catalogue (`note.coins`, `note.door`, `fight.fall`, `fight.death_you`, `pt.frogs`, the five new `place.*`) stay `wanted` and silent until a take is chosen; the others are added with their take. Where a CC0 recording already lies in
`keep/audio-libraries` it is named as a candidate. Cut it with `tools/sound_loops.py` and put it on a listening page for
the user before it ships. Every one plays at its source except the interface and notification sounds.

| Sound (id) | Trigger | Where it plays | Recording needed | Candidate in keep |
|---|---|---|---|---|
| Item picked up, dropped (`item.get.<kind>`, `item.drop.<kind>`) | MUME's get and drop lines, typed by mumetext (CharItems.item_event) | at the figure that does it | short handling takes by kind: light, metal, cloth, coins | kenney/rpg-audio `cloth*`, `metalClick`, `handleCoins*`, `dropLeather` |
| Worn, wielded, removed (`item.wear.<kind>`) | wear, wield, remove lines | at the figure | a blade drawn, cloth, mail settling | kenney/rpg-audio `drawKnife*`, `clothBelt*`, `beltHandle*` |
| Buy and sell (`note.coins`) | the shop's buy and sell lines | at the player (notification) | a few coins counted on a counter | kenney/rpg-audio `handleCoins*` |
| Door by kind (`note.door` → `door.<kind>.open`/`close`) | MUME's door lines and the door state | at the door | wood door open and close, iron gate, portcullis, secret stone door grinding | kenney/rpg-audio `doorOpen_*`, `doorClose_*`, `creak*`; opengameart `chain-winch-sounds` (portcullis) |
| Deathtrap scream (`you.fall_scream`) | falling into a room flagged DEATHTRAP | from your body, with the room's echo, fading as you fall, then a thud | a long falling scream, CC0, Wilhelm-like (never the Warner recording) | none fitting: `voice/man_scream_*` are short hit screams |
| A body falling (`fight.fall`, `fight.death_you`) | death staged, bashed down | at the body | heavy fall on the ground | opengameart `5-hit-sounds-dying`, `37-hitspunches` |
| Mob notices you (`mob.<voice>.notice`) | a mob's first move on you | at the mob | war cry, growl, hiss, screech by voice | opengameart `orc-voice`, `16-monster-growls`, `bear-growls`, `monster-snarls` |
| Mob idle (`mob.<voice>.idle`) | now and then while a voiced mob stands near | at the mob | quiet growl, snort, buzz, undead moan | opengameart `undead-moans`, `hungry-ghoul`, `ghost-monster-voice-moaning-growling`, `dog-growl` |
| Mob heavy hurt (`mob.<voice>.hurt.heavy`, event `mob.hurt.<voice>.heavy`) | a blow at the hard-blow threshold | at the mob | a stronger pain cry per voice (until then the hurt cry plays louder and lower) | opengameart `grunts-male-death-and-pain`, `80-cc0-creature-sfx` |
| Mob special attacks (breath, poison bite, web, fear roar, trample, howl, undead drain) | needs typed kinds in mumetext first | at the mob | one take each | `wolf-monster-sound` (howl); the rest none checked |
| Owl at night (`pt.owl` stinger) | forest, field and hills beds at night | random bearing 10–30 m | an owl hoot | none CC0: only CC-BY / CC-BY-SA owls were seen (SOURCES.md) |
| Frogs (`pt.frogs` stinger, marsh by night) | marsh bed, night, spring to autumn | random bearing 4–15 m | a frog chorus burst | none: `opengameart/frogs` holds pictures only |
| Stable (`place.stable`) | rooms named or read as stables, STABLE and PET_SHOP flags | the room's place bed | horses snorting, shifting on straw, a whinny | opengameart `horse-trotting` (hooves only); no snort found |
| Barracks (`place.barracks`) | barracks, guardrooms | place bed | mail clinking, a bench, low talk, a far order | opengameart `crowd-shoutingspeaking-ambience` (talk), `metal-interactions` |
| Guild hall (`place.guild`) | guild rooms by words and guild flags | place bed | a quiet hall: a page, a practice blow, low talk | kenney/rpg-audio `bookFlip*`; `background-voices` |
| Quay (`place.docks`) | quays, piers, docks, FERRY rooms | place bed | water knocking on piles and hulls, a rope creaking, far gulls | `sea-and-river-wave-sounds`, `tree-creaking` |
| Graveyard (`place.graveyard`) | cemeteries, burial grounds | place bed | still air, wind in grass, no voices | `windy-ambient-noise`, `crow-caw` |
| Kick (`blow.hit.natural.kick`) | a kick landing | at the one kicked | a dull foot thud (it now plays the blunt hit) | opengameart `37-hitspunches` |
| Arrow in flight and landing (`fight.arrow.fly`, `fight.arrow.land`) | a missile blow: between the shooter and the target; a miss lands in the ground | moving from the shooter to the target; at the target | an arrow whistling past, an arrow thudding into wood or earth | opengameart `air-whoosh`, `swishes-sound-pack` (whoosh only) |
| Sneak (`skill.sneak`) | none: MUME sends no line when one starts sneaking (a mode, StepSounds silences the steps) | — | none needed until a typed event exists | — |

## Reliability and maintenance

- **Timing.** The timing probe cancelled a staggered gather before its scheduled start. The next tick still started it with zero lifetime. A delayed finite sound also adds the delay to its duration but only counts down after starting. Use one start time and one absolute deadline, with cancellation before start releasing the slot immediately. Clear per-sound cooldowns at session reset. See `shot_voices.gd:155–165,188–212`.
- **Mix reset.** A direct darkness touch followed by `SoundEngine.forget()` left the 1,800 Hz filter active until its natural expiry. Reset active touches and reapply the baseline. The master filter includes Notify. The spell mix task explicitly permits this in its implementation notes, while the acceptance text promises untouched notifications. Follow the untouched Notify contract and verify the route, including darkness. A game-audio bus under Master would let notifications bypass spell filtering while still respecting master volume and limiting.
- **Authoring.** `spatial`, `band` and `variants` describe intent. Code chooses positions and the actual files array determines variation. Priority and busy thresholds are spread across multiple producers. Share the catalogue instance, validate metadata and centralise playback admission. Keep the domain-specific event interpretation with combat, skills, movement, UI and spells. Add low-cost counters for accepted, muted, out of range, loading, missing, cooldown and capacity drops. A counter should make a failed cue explainable without reading the whole event log.
- **Controls.** The full Sound page has channel controls. The compact strip has a master slider and mute, music and ambience switches inside the popup. The accepted two-button strip with direct mute, per-channel sliders and a settings link remains unfinished. The Sound page also advertises doors and levels before those dedicated cues exist. See `src/runtime/hud/sound_strip.gd:17–71`, `sound_page.gd:27–45` and the sound strip decision in `docs/adr/0276-*.md`.
- **Release.** The audio data, sounds and zones are distributed through different packs. Validate the installed combination with an asset-resolution test. The project's zone music decision in `docs/adr/0274-*.md` still calls for a decision before expanding beyond alpha. This review did not assess licensing.

## Proposed order

1. Correct caster and target roles and protect notification capacity. Test from the typed input to the actual voice and bus.
2. Connect player reaction rules and confirm successful spell outcomes. Fix delayed cancellation, load failure and reset behaviour in the same playback layer.
3. Add a coverage report that distinguishes planned, intentionally silent, dynamic and missing assets. Test the shipped pack separately from synthetic fixtures. Track ratios for prioritisation without freezing today's room counts in tests.
4. Fill the most audible gaps, then check door transmission, direction and mix on the offline route.

The engine already has a useful separation between events, data and playback. A new scripting framework or replacement audio engine would leave the observed failures in the integration paths.

## Verification and reproducible evidence

All 18 selected Godot smoke scripts reported passing assertions across the batch and individual headless runs. That covers 1,174 checks counting each script once. All 18 Python tests across five modules passed, including the FFmpeg levels test. These results cover the selected audio paths only.

Two smoke scripts logged an engine error even though their assertions passed. The bed-stinger and point-sound fixtures free a captured map window before the engine finishes processing. The stack runs through `Contexts.window` into `RoomAcoustics._process`. The bed-stinger error repeated in isolation. The point-sound rerun was clean. This evidence does not establish a gameplay crash.

**FIX.1165 · Test ownership.** The combined gate reproduced both window errors and four bus errors during mute changes. The test engines now release listeners before their window and camera dependencies. The stinger test creates its audio buses before changing the settings. All 79 checks passed separately and together without engine errors.
