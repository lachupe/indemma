---
id: "FEAT.551"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "Sound"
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
