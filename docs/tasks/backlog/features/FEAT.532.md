---
id: "FEAT.532"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
landed: "3bdc54d1b38a 2026-12-09"
closed: "2026-12-10"
---

# FEAT.532 — Fight and world sounds from their sources: tells while idle, damage and heavy damage, swings, hits, casting, spells landing, blows on others
## Goal and scope

Parent: [FEAT.454](FEAT.454.md) (the concept, its catalogue data/audio/sound_catalogue.json and Fable's review of
2026-12-01, whose "Review corrections" hold unless this record or the 2026-12-06 refinement says otherwise).

The user, 2026-12-06 (verbatim): "Take over the big sound and music topic. Start with simple refinement, then fable
review, then introduction of the basic sound system,  setting entry, shortcut settings over minimap (mute, music on&off,
ambient on or off, volume) Then add music by freya, then ambient sounds of the room or small subzone or biome, then add
sound effect described by the room desc or obvious from descirption. Then add additional sounds in combat and outside:
* direct tell in case of idle * damage, heavy damage * swings, hits, casting, spells landing, damage on others. Do this
as directional sound. Sounds have sources, esp in fps"

Step 5 (the user: "additional sounds in combat and outside ... Do this as directional sound. Sounds have
sources, esp in fps"):
- a direct tell while the player is idle (no input for a while, or the window not focused): a notify sound;
- damage on you, heavier for heavy damage (blow weight);
- swings, hits, parries and dodges at the figures, at the director's blow times (CombatBlows answer/clang), not at the
  packet;
- casting (a murmur while you cast, a whisper at a hostile caster), spells landing at their target, one sound per
  spell family carried from caster to target;
- blows and spells on others, from where they stand, quieter.
All from their sources in 3D; in first person they come from around the eyes. Stagger, merge and voice caps keep
what lands together audible.

Fact and owner: new: sound.world_source (where a world sound plays from), one owner in src/runtime/audio/; drawn check in the same branch

## Review 2026-12-06 (Fable, second: <storage>/ui/sound-review-fable-2.md)

These override the scope above where they differ.
- The first review's hooks in combat_blows.gd still stand (answer, clang, release) (S5.1).
- Swings get their own sound through a third signal; the whoosh ends before the impact (swing and impact are `lands`,
  0.3 s or more, apart); a miss is the swing alone (S5.2).
- Heavy damage is hard_blow(), the jolt's threshold (S5.3).
- A hit on you is placed about 1.2 units towards the attacker, or it has no direction (S5.7).
- The tell hooks SessionController.remember_teller(); no input-idle tracker exists yet: add one (S5.6).
- May split in two branches: fights and the tell, then spells (S6).

## Acceptance

- Every listed event has a sound placed at its source; a blow on the left is heard on the left, in third and first
  person.
- Rule tests: placement by perspective, stagger and merge, caps; a replay tool lets the user listen without the
  character.

## Validation

Rule tests under the dummy audio driver; quick_gate; the user listens before the next step starts (FEAT.454).

## Decisions and evidence

The order of steps is the user's of 2026-12-06 (FEAT.454 "Refinement 2026-12-06").

## Spell and cast sounds: FxPlayer's cues (agreed with the Spells and skills session, 2026-12-06)

The user (to both sessions): "Align with sounds session to get sound effects for all spells, casts etc".
- One clock: spell and cast sounds hang off FxPlayer's cues (src/runtime/world/fx_player.gd, fact fx.event_look, ADR 0264) at the
  moments it draws. FxPlayer emits `sounded(cue, phase, source: Node3D, at: Vector3, facts)` for gather, release, fizzle, backfire,
  carrier, impact, kill and ended (ended stops a gather loop or a flying carrier); the SoundEngine subscribes through
  ctx.ui.combat. A signal because audio is the features layer and FxPlayer the world layer.
- Emitted before the Settings > Comfort > Spell effects check: sound is independent of the visuals.
- The sound catalogue is keyed by the cue and phase ("spell/fireball:release"), with the school as fallback; data/fx/effects.json
  stays visual only. The spells' sound replaces this ticket's own spell hooks (no second hook on CombatBlows.release()).
- FEAT.523-526 (portals, arrivals, mushroom, icy ring, skills, stealth, watch room) reuse the same signal.

## Review 3 corrections (Fable, 2026-12-06: <storage>/ui/sound-review-fable-3.md, section A; agreed by Spells and skills)

These override "Spell and cast sounds" above where they differ:
- `sounded` comes from FxPlayer's cue record, emitted before the look-up, the mode and the budget checks: with effects
  off, the budget full, a spell with no effects.json row, or no figure resolved (source null, `at` the best place known).
  The rule test pairs gather with ended, also with effects off and the budget full.
- Blows go on the blow signals only, clang included; spells on `sounded` only; never both for one event (an attack
  spell's hit is not sounded twice).
- facts carries yours, school, level, lands_at and serial.
- The spell's school comes from data/spells/spells.json (fact spell.identity, Spells and skills' owner, one loader in
  src/shared/data/), not from effects.json.
- Each built-in sound names its one source event in sound_catalogue.json (`on`), read by one mapper (ADR 0272).

## Built: fights and the tell (branch feat/fight-sounds-532, 2026-12-09)

The first of the two branches of review 2 (S6): swings, hits, parries, blocks, dodges, damage and heavy damage, blows
on others and the direct tell. Spells and casting (the second branch) wait for FEAT.542 to land.

- Signals `CombatDirector.blow_swung` and `blow_contact` (emitted by CombatBlows.strike(), answer() and clang(), never
  for a spell), with `catching_up` set for the time of `CombatBlows.flush()`.
- `FightSounds` (the rules), `ShotVoices` (eight placed and four unplaced one-shot voices, caps, stagger, the least
  important giving way), `SoundPlace.of_contact()` (a blow on the player 1.2 towards the attacker), `NotifySounds`
  (the tell; idle is the window in the background or 60 s with no key or click). `docs/current/session-and-protocol.md`
  has the signals and the `on` events.
- Settings > Sound > Tell sound: when idle (default), always, never.
- 26 fight files and the tell from the CC0 libraries (Kenney impact, RPG audio and interface sounds; OpenGameArt RPG
  sound pack and 80 CC0 RPG SFX), made by `tools/sound_loops.py` and levelled by peak (fight -6 dBFS, notify -12 dBFS);
  the sources are in the pack's LICENSE.md. Chosen by name and length, not by ear: the user's listen decides them.
- `tools/sound_replay.gd`: a scripted fight (the player, an orc, a man) in the running game, with `--sound`.

Decided here (Fable, the user away):
- A sound's event is a list (`on`), since slash and cleave share one sound; `fight.miss` is dropped (a miss is the
  swing alone, review 2 S5.2).
- A fall of the hit points is checked 0.15 s after it arrives and is silent when a blow on the player was reported or
  landed within a second either side: the vitals and the blow's line come in either order, and the blow plays later
  than its line.
- The stagger is each sound's own `cooldown_s`: a second start inside it waits for it, at most 80 ms, else it is merged.
- Not built: "mute when the window is not focused" (review 2 S5.6 mentions it; the user's list does not), the reverb
  buses and a World limiter (review 2 S6): the Master limiter of FEAT.528 stands. The last line the player sent is not
  tracked apart from the keys that typed it.

## The user's first listen (2026-12-09, verbatim)

"Block sound does not sound mm real. its like someone hits a plastic can with a wooden stick. Not metal vs metal or may
be metal vs some leather armor etc

Parry also

pierce has longer sound then slash. I assume pierce should be faster.

Crush sounds - plastic and the wooden stick too. They should be more impressive, more brutal.

Beasts sounds - not sure i like them much. THey sounds more like feasting after the fight, not a combat bite.

The hurt damage is the one i do not quite like.

What about screams? Some special effects to very hard hits, a bit different sounds for shatter. For VERY HARD or
whatever the messages were?

tell sound is also a beat bleak. We should have a sound for group tell too."

What follows from it:
- Block, parry, pierce, crush, beast, hurt and the tell get new files; slash and swing were not faulted and stay unless
  the new parry asks for a matching blade. 16 more CC0 packs were fetched (recorded sword clashes, shield blocks, weapon
  impacts, punches, bone cracks, male pain voices, creature snarls, notification tones; the kept libraries' SOURCES.md,
  third batch). The user picks by ear on the second audition page (124 clips in 10 groups, each with a code; the
  code-to-file table is `auditions/532-2.json` in the kept libraries).
- New events: `blow.hard.<effect>` (a shatter's own layer, bone breaking, instead of the hard blow's wet one) and
  `tell.group` (MMapper.Comm.Group from another speaker, under the Tell sound setting's rule).

The user's second listen (2026-12-09, verbatim): "X15 for sure out - has some extra sounds in it. Just realised, if we
voice our characters, we need lots of sounds for all races and all sexes. Lets not do that right now. The rest seems to
be good. We can mix them and use a few, store the rest for alternatives"

- No voice of any character: no cry, no scream, and the hurt is a plain body hit (audition H10-H12), never a voice.
  Voices by race and sex are FEAT.551's (mob voices) and FEAT.544's (player sounds) question, later.
- The mix (Fable's, from the clips the user passed; codes of the second audition): parry P2 P3 P6 P4, block B2 B3 B7
  B8, pierce I1 I2 I3 (I3 cut to 0.3 s: the user wants pierce faster than slash), crush C1-C4, beast A1-A4, the heavy
  layer X11-X13, shatter X1 X3 X4, hurt H10-H12, tell T1, group tell T5; slash, swing and dodge as they were. The
  rest stay in the kept libraries with the audition's table (`auditions/532-2.json` there).

The user, later the same day (2026-12-09, verbatim), reversing the no-voice line above: "Actually, we do need char
sounds. May be add some 2 - male and female for now. For all races right now. Man more manly, i guess. female - may be
two variants: one elf like for all west side women and one for the dark side."

- Built on feat/char-voices-532: events `you.cry.<man|woman>.<side>` and `you.scream.<...>`, heard by the nearest
  named row: `you.cry` the man's (every race), `you.cry.woman` the west side's women, `you.cry.woman.shadow` the dark
  side's. The voice is read from the played profile's sex and side at the moment of the cry (ProfileStore.opened).
- When (Fable's): a hit on the player cries, a hard one screams; a heavy fall of hit points with no blow screams, a
  plain one cries; a cry at most every 2.5 s, a scream every second; none in a burst catching up; none for the
  player's own blows or for anyone else.
- The user on the voice audition (2026-12-09, verbatim): "Dark side woman should be orc or troll." and "Otherwise
  sounds ok to me - you pick".
- Files (Fable's pick, by the user's word): 25 CC0 takes in `assets/sounds/voice`: the man is the adventurer's hurt
  takes lowered (cry) and a second man's short screams; the west side's women two recorded women (cry) and high
  screams; the dark side's women the orc voice raised a little (grunts for the cry, growls for the scream). Sources in
  the kept libraries' SOURCES.md, fourth batch; audition table `auditions/532-voices.json` there.

## Built, second branch: spells and casting (feat/spell-sounds-532, 2026-12-09)

- `SpellSounds` listens to `FxPlayer.sounded` and reads only its facts. Gather: a murmur in the caster's voice (six
  voices; plain is the fallback), ended at the release, the break or the end; lower when strained. Break and backfire:
  their own sounds. Carrier: the spell's group sound at the caster (14 groups and `other`; a named spell's own row
  first: bless a bell, black breath a breath, raise dead a swell). Impact: the strike for a carried spell, the group
  sound for a spell with no carrier; on the player with no place plus a dull thump. Others' casts 6 dB quieter; size
  by level (below 7 smaller and higher, from 14 lower).
- Files: 63 CC0 takes in `assets/sounds/spell` and `assets/sounds/cast`, none longer than 1.5 s (the user,
  2026-12-09: "Make them not too long btw. Sound queue is precious"), chosen by Fable by description after the user's
  "you pick" on the voices; the kept libraries' SOURCES.md, fifth batch. The user's listen in game may swap any.
- The old wanted rows are gone (spell.arcane, dark, divine, door, create, heal; cast.start, release, broken, refused,
  enemy_start).
- Not built, from the approved list's touches (they need bus effects, not one-shots): the Elbereth cry on dispel
  evil, black breath ducking ambience and music, darkness dulling the highs, hold's near silence. FEAT.581 carries
  them.

The user's listen of the built spell and voice files (2026-12-09, verbatim): "plain sounds move elvish to me, then
elven. lightning 2 sounds a lot like fireball. THought i "hear" the point. lightning 1 and 2 sound too cartoonish, not
lightning. frost 3 is nice. earth 2 is nice. force 2 - too synthy. force 3 - too ... non tolkien. bane 2 - great.
shadow - both seem not shadow to me. electronic. light - does not fit at all i think. I expect some chantic or organ
like stuff, i think. Am i right? mind - no fit. ward - loving it. mend - no fit. sight - too long, no fit. travel - 1
fits perfectly. make - 3 i think is ok. man cry - 1 and 2 are nice. woman - 1 and 2, rest are hentai. woman sceram are
more like girls imho but ok, pick 1. man screams are not scream, theyu are cry's. woman dark cry - 2 and 3. screat - 3
and may be 1 (orc and troll)"

- Done from it: the elven murmur takes the old plain takes, plain the old west ones, west three other chants.
  Kept as picked: frost 3 (with two more of the same ice), earth 2, force 1, bane 2, ward, travel 1, make 3, man cry
  1-2, woman cry 1-2, woman scream 1, dark cry 2-3, dark scream 3 and 1.
- Replaced (Fable's, by description, for the next listen): lightning is two cuts of recorded thunder; shadow ghost
  moans and a breath; light three cuts of an ethereal chant (no CC0 organ or choir was found); mind a ghostly hum;
  mend a spoken healing and a restore tone; sight two short bell notes (0.6 and 0.7 s); earth gains a rumble, force
  an air whoosh; the man's scream is his own dying takes, lowered like his cry.

## Handoff / resume

Updated: 2026-12-09
Commit: feat/fight-sounds-532
Implemented: the fights and the tell (see "Built").
Validation: tests/fight_sounds_smoke.gd (57 checks), tests/test_sound_catalogue.py, tests/test_sound_levels.py; tools/sound_replay.gd plays every fight id in the running game.
Next action: gate and hand over; the user listens in game; then the second branch, spells and casting on FxPlayer.sounded, after FEAT.542 lands.
Blockers / unverified: the mix is heard clip by clip on the audition page, not yet in a fight in game.

- The user's listen, 2026-12-09 (verbatim): "west casting sounds more like black speech or something", "lightning - first
  two only fit call lightning or so. For grasp and lightning both the sound shoul be faster, snappier", "force 3 - remove",
  "travel, remove 2 and 3", "other - also very electronic". Done: the west murmur is the soft chant; the thunder takes are
  call lightning's own (spell.named.call_lightning), the lightning group is three snaps of 0.4 s; the unknown-group
  spell is a bell; force 3 and travel 2 and 3 were old files the catalogue no longer used: 24 such files are removed
  from the pack.

### Closed on the user's word (2026-12-09)

The user: "You can close sound tickets, i will be testing in the game later" and, to the Coordinator: "sounds tickets: close them, i will raise fix if needed".
