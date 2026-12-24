---
id: "FEAT.551"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "mume-d5"
landed: "d651911cf177 2026-12-24"
implementers: ["fdac586b-80ce-54e8-b504-721b8751231e", "mume-d5"]
review: {"reviewer": "claude-reviewer", "day": "2026-12-24", "sha": "5a766bb330", "verdict": "land", "check": ["mob_voices_smoke"], "source": "storage/sounds-1222/special/review-final.md (independent, fresh context; LAND on the second look)", "topic": {}, "recorded_by": "fdac586b-80ce-54e8-b504-721b8751231e"}
stage: "baking"
branch: "feat/special-attack-sounds-1224"
worktree: "mume3d-sound"
stage_note: "package wide1224e"
assignment: {"session": "fdac586b-80ce-54e8-b504-721b8751231e", "name": "mume-d5", "machine": "archalpha", "worktree": "mume3d-sound", "branch": "feat/special-attack-sounds-1224", "started": "2026-12-24T09:15:21Z"}
---

# FEAT.551 — Mob voices: each mob sounds by its race when it notices you, attacks, is hurt, dies, idles, and in its special attacks
## Goal and scope

Parent: [FEAT.454](FEAT.454.md). The user, 2026-12-06 (verbatim): "Ohhhh, sounds different mobs do. When hit, when attacked,
when damaged, special attacks".

Every mob has a voice and the voice has moments:
- notice / aggro (a war cry, growl, hiss, screech when it attacks or spots you);
- attack (an effort grunt or snarl on its swing, timed to the blow);
- hurt and hurt heavy (on a blow landing on it; heavy at FEAT.532's hard_blow threshold);
- death (a cry, then the fall);
- idle, now and then while near you (growl, snort, buzz, moan);
- special attacks, each its own sound: breath, poison bite or sting, web, fear roar, charge or trample, a howl calling
  others, an undead drain.
Voices: a data table maps the mob database's race (data/mobs/mobs.json `race`: 906 of 1004 mobs have one, 2026-12-06) to a
voice (orc, troll, wolf, spider, snake, person kinds by size and gender where MUME says so...); ids
mob.<voice>.<moment> -> mob.<kind>.<moment> (beast, person, undead, insect, bird) -> mob.<moment>, every id tried with
SoundCatalogue.has(), so every mob always sounds. The catalogue holds ids only; the race table is the one owner of a mob's voice.
Placement and timing: at the mob (its figure), on the frame of the typed event (FEAT.532's ShotVoices pool, Fable review 4
section F: priority, cooldown per mob, max instances, variants and pitch from the catalogue); in a crowd the nearest few
voices sound; the player's blow, the mob's cry and the hit sound line up.
Sources (ADR 0272): the typed fight events (MMapper.Combat.Event: who, whom, how hard) and the mob database; special
attacks need their own typed kinds in mumetext (indemma-libs) where none exists, wired end to end.

Fact and owner: new: sound.mob_voice (which voice a mob speaks with), owner the race-to-voice table's reader in src/runtime/audio/; drawn check in the branch.

## Acceptance

- An orc's war cry, hurt grunt and death cry come from the orc on the frame of the event; a wolf and a spider sound different.
- A mob of a race with no voice yet sounds by its kind, else the plain set; never silent by a missing file.
- Ten mobs in a fight do not all cry at once (per-mob cooldown, nearest few voices).
- Rule tests on made events and a made race table; no test reads which mob has which voice.

## Validation

Rule tests under the dummy audio driver; quick_gate; the user listens. Files by candidate pages (the user picks).

## Decisions and evidence

After FEAT.532's base (ShotVoices and SoundCues) and its blows; beside FEAT.550 (action sounds). Proposed by the Sound
session 2026-12-06 in answer to the user.

## Handoff / resume

Updated: 2026-12-06 CET
Commit: none
Implemented: nothing
Validation: none
Next action: after FEAT.532's blows
Blockers / unverified: FEAT.532 (ShotVoices); typed kinds for special attacks in mumetext

## Built, slice 1 (2026-12-09, branch feat/mob-voices-551)

The user, 2026-12-09 (verbatim): "Undead sounds". Built as the first slice of the whole mechanism, undead first.

- Moments: attack (on the mob's swing), hurt (a blow lands on it), death (new signal CombatDirector.slain, emitted
  where the death is staged). Not yet: notice, idle, heavy hurt, special attacks (need typed kinds).
- Voice: data/audio/mob_cries.json maps the mob database's race to a kind or kind.voice; MobVoices.voice_of (fact
  sound.mob_voice); the event is mob.<moment>.<voice> and the catalogue's longest prefix gives the kind's cry where
  a voice has none (a bear's death is the beast's).
- Voices with files (assets/sounds/mob, 47 takes of 1 s at most): undead (also spirits), beast (plain), wolf (warg,
  dog, fox), bear, boar, rat, bat, bird, insect (spiders too), orc, troll (giants, dragons), person (men, elves,
  dwarves, hobbits: one man's voice).
- Played by FightSounds at the mob; a mob rests between cries (attack 4 s, hurt 1.5 s); in a busy fight the cries
  of fights that are not yours or your group's are dropped.
- Fable's decisions (the user away): races with no fitting file are silent, not growling (plants, statues, fish,
  deer, horses, cattle, sheep, snakes, frogs, ents); a name the mob database lacks (other players) is silent, so
  the acceptance line "never silent" is not met for those and stays open; women among person mobs use the man's
  voice until MUME's gender is read.
- Files chosen by their authors' names and by measurement, not heard by Fable. Listen:
  https://claude.ai/artifact/VyGLHuhUg5A9SpWTRD6krd
- The user's listen, 2026-12-09 (verbatim): "person attack two sounds like "feuer", not the best". Swapped for a
  short grunt (attack4, 0.3 s: too short to be a word).
- The user, 2026-12-09 (verbatim): "person death "game over" also". Swapped for the pack's wordless death cry (death0).

### The user's listening, third round (2026-12-09)

The user: "undead death and hurt feel like swapped places." "beast hurt 2 - silly, remove" "wolf death 1 has some
interference noises over it."

Done: the undead hurt and death takes changed places; the beast keeps one hurt take; the wolf's death is one take, the
howl of the creature pack, the noisy one is gone.

## Slice 2026-12-17 (branch feat/sound-content-1217)

The user, 2026-12-17 (verbatim): "Partly done, work left: ... * Five sound-content features: FEAT.550, 551, 553, 564 and
584. ... COntinue work on thise".

- Wired: heavy hurt. A blow at FEAT.532's hard-blow threshold on a voiced mob cries `mob.hurt.<voice>.heavy` at the mob,
  even inside its 1.5 s rest (MobVoices.said, FightSounds.voice_shot). No voice has a heavy take yet, so the catalogue's
  longest prefix gives the voice's own hurt cry (undead, orc, troll, wolf, rat, insect, person and the beast's), played
  3 dB louder, a little lower (pitch 0.9) and one rank higher. A heavy take of its own, once added with
  `on: mob.hurt.<voice>.heavy`, plays as it is.
- Takes: the installed `mob/*_hurt_*` takes; no new files.
- Remaining: notice (war cry), idle, special attacks (typed kinds needed in mumetext first), heavy takes of their own,
  other players' voices. Listed in [Recordings still needed (2026-12-17)](../../../plan/sound.md#recordings-still-needed-2026-12-17)
  with keep candidates (undead moans, orc voice, monster growls).
- Tests: tests/mob_voices_smoke.gd (heavy cries through the rest; fallback to the hurt cry; louder, lower, higher rank).

## Creature and arrow triggers, 2026-12-23

feat/sound-mob-arrow-1223 @ 2a4e1e1af6, handed over, no bake. Done: mob notice and idle cries, a missile's flight sound (fixed point halfway, no real flight data). Reviewed: LAND, storage/sounds-1222/review-mob-arrow.md. The ticket stays open. Left: FEAT.551 special attacks, and recordings for the kinds whose takes the user dropped; FEAT.584 the arrow's landing.

## Landed in part, 2026-12-23

The triggers of 2a4e1e1af6 are on main. Reopened: the work named under 'Left' above is still to do.

## Note 2026-12-24

2026-12-24: recordings landed (d651911cf1). Open: special attacks (typed kinds in mumetext first), heavy-hurt takes, other players' voices. No new work started: waits for the user's word.

## Independent review 2026-12-24 · 3321cc405695 · independent Opus reviewer

- reviewer: independent Opus reviewer
- day: 2026-12-24
- sha: 3321cc405695
- verdict: land
- check: mob_voices_smoke, fight_sounds_smoke
- remaining: special attacks, own heavy-hurt takes, other players' voices, notice and idle for kinds without takes
- source: <storage>/sounds-1222/review-recordings.md
- recorded_by: fdac586b-80ce-54e8-b504-721b8751231e

## Independent review 2026-12-24 · 5a766bb330 · claude-reviewer

- reviewer: claude-reviewer
- day: 2026-12-24
- sha: 5a766bb330
- verdict: land
- check: mob_voices_smoke
- source: storage/sounds-1222/special/review-final.md (independent, fresh context; LAND on the second look)
- recorded_by: fdac586b-80ce-54e8-b504-721b8751231e
