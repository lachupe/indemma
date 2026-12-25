---
id: "FEAT.584"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
implementers: ["fdac586b-80ce-54e8-b504-721b8751231e", "mume-d5"]
landed: "5a766bb330b2 2026-12-25"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# FEAT.584 — Skill sounds: bash, kick, backstab, rescue, track and the other skills sound when used, on you and on others
## Goal and scope

The user, 2026-12-09 (verbatim): "We need sounds for skills, for riding, for walking (on different terrain), echo for
that etc."

Parent: [FEAT.454](FEAT.454.md); riding and walking are FEAT.550, the echo FEAT.552. This is the skills: each skill
used in sight sounds from the one who uses it (bash a heavy shield slam, kick a thud, backstab a quick blade, rescue a
shout, track, hide and sneak a soft rustle, pick a lock, shoot a bow and its arrow landing, flee), failed or landed.
Sources of the events (ADR 0272: no game text in src/runtime/audio): typed skill events from mumetext (indemma-libs);
where a skill has no typed event yet it is added there first and wired end to end. Plays on ShotVoices like the
fight sounds; one catalogue row per skill with a fallback row for any skill.

Fact and owner: extends sound.world_source (FightSounds) or a new owner beside it, decided when built.

## Acceptance

- A bash, a dodged bash, a backstab, a rescue, a flee and a bow or crossbow made ready sound from the one who does them.
- Any skill started has at least a soft sound; the player's own is never dropped.
- Rule tests on made events; no game text in src/runtime/audio.

## Validation

tests/skill_sounds_smoke.gd; quick_gate; the user listens.

## Decisions and evidence

Built, slice 1 (2026-12-09, branch feat/mob-voices-551): the typed events already exist on CombatFeed (bash,
bash_dodged, backstab, rescue, flee, ranged_ready, skill), so nothing was needed in mumetext. SkillSounds
(src/runtime/audio/skill_sounds.gd, fact sound.action extended) plays skill.* rows: bash, bash_dodged, backstab,
rescue, flee, shoot_draw (nock, aim), shoot_load, use (any skill started: skill.use.<name>), pick. 15 CC0 files,
assets/sounds/skill. Fable's decisions (the user away): only a skill's start sounds, not its end or break; a failed
or refused rescue and a flee that succeeded are silent (the steps carry the running). Left: kick, track, hide and
sneak have only the plain rustle; an arrow in flight and landing (the shot itself is an ordinary blow); doors, items
and shops (FEAT.550). Files chosen by name and measurement, not heard by Fable.

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>

- The user's listen, 2026-12-09 (verbatim): "bash - does not fit at all / bash dodged too / backstab - ok / rescue - too long and who is it? The one rescued or the rescuing? / page - too long, unclear why this sound / open close - what? doors - does not fit / swim - strange / west casting sounds more like black speech or something / lightning - first two only fit call lightning or so. For grasp and lightning both the sound shoul be faster, snappier / force 3 - remove / travel, remove 2 and 3 / other - also very electronic" and "The rest, where i did not comment - fits". Done: bash is a heavy body blow (punch), a dodged bash the rush
  through air (a swing), the rescue is the rescuer's short shout (0.5 s) at the rescuer.

### The user's listening, third round (2026-12-09)

The user: "bash has to be a bit more prominent. It is a guy hitting another guy and that second one is send flying and
toppling all over." "backstab 2 is bad, remove, keep 1" "Actual shooting bow and crossbow sounds are missing"

Done: bash is built from beats (the punch, plate on impact, then three tumbling thuds over a second), 3 dB louder and a
rank higher; backstab keeps take 1; a bow shot is a new sound `fight.shoot` (three takes of a longbow and a recurve
bow) heard on the swing of a missile verb (`blow.swing.missile`), where the blade's whoosh played before; drawing and
loading use the nock and the bolt of the same recordings. Fable's decision: a crossbow's release is not told apart
from a bow's at the blow (the verb is "shoot" for both), so both sound as the bow for now.

## Slice 2026-12-17 (branch feat/sound-content-1217)

The user, 2026-12-17 (verbatim): "Partly done, work left: ... * Five sound-content features: FEAT.550, 551, 553, 564 and
584. ... COntinue work on thise".

- Wired: kick. A kick is a blow verb, not a skill, and its class (natural) played the beast's bite. A blow's event now
  carries its class and its verb (`blow.hit.natural.kick`, FightSounds.blow_event, WeaponKinds.verb_root), so a kick,
  a butt, a charge and a trample land as the blunt thud (`fight.hit.crush`) while bites, claws and stings keep theirs.
- Wired: hide and track have their own rows. Hiding is a soft rustle of leaves (`skill.hide`, step/leaves takes),
  tracking a scuff of the ground (`skill.track`, step/gravel takes), 10 dB under the step, at the one who does it
  (another's tracking line names them; your own has no place).
- Takes: installed step takes reused; no new files.
- Remaining: sneak has no typed start (MUME's sneak is a mode; StepSounds already silences the steps), an arrow's flight
  and its landing in wood or earth on a miss (the hit itself is the pierce sound at the target), a kick's own foot thud.
  See [Recordings still needed (2026-12-17)](../../../plan/sound.md#recordings-still-needed-2026-12-17).
- Tests: tests/skill_sounds_smoke.gd (hide and track have their own sound, a blow's event carries its verb, a kick is a
  thud not a bite, a missile's swing keeps the bow).

## Creature and arrow triggers, 2026-12-23

feat/sound-mob-arrow-1223 @ 2a4e1e1af6, handed over, no bake. Done: mob notice and idle cries, a missile's flight sound (fixed point halfway, no real flight data). Reviewed: LAND, storage/sounds-1222/review-mob-arrow.md. The ticket stays open. Left: FEAT.551 special attacks, and recordings for the kinds whose takes the user dropped; FEAT.584 the arrow's landing.

## Landed in part, 2026-12-23

The triggers of 2a4e1e1af6 are on main. Reopened: the work named under 'Left' above is still to do.

## Note 2026-12-24

2026-12-24: arrow strikes and stable landed. Open: an arrow on mail (the model's takes had too little impact), a missed arrow in earth or wood, sneak's start, a kick's own thud.

## Independent review 2026-12-24 · 80d5387e1789 · independent Opus and Sonnet reviewers

- reviewer: independent Opus and Sonnet reviewers
- day: 2026-12-24
- sha: 80d5387e1789
- verdict: land
- check: fight_sounds_smoke, skill_sounds_smoke
- remaining: an arrow on mail, a missed arrow in earth or wood, sneak's start, a kick's own thud
- source: <storage>/sounds-1222/review-recordings.md, review-model.md
- recorded_by: fdac586b-80ce-54e8-b504-721b8751231e

## Independent review 2026-12-24 · 5a766bb330 · claude-reviewer

- reviewer: claude-reviewer
- day: 2026-12-24
- sha: 5a766bb330
- verdict: land
- check: skill_sounds_smoke
- source: storage/sounds-1222/special/review-final.md (independent, fresh context; LAND on the second look)
- recorded_by: fdac586b-80ce-54e8-b504-721b8751231e

## Spell design 2026-12-24

The user: "impact sound, aftereffects and reverbs afterwards. Quick, impressive. This is the design I was looking for in general"; "The moment you see the lines, the spell already landed"; "not just attacking ones ... this should be the general concept"; "There are some delayed actions, like casting, but most land instantly". Trials and verdicts: storage/sounds-1222/round3.py, round4.py, special/verdicts-1224.md. To build: one sound at the spell's landing in place of flight plus generic spell.land; own rows for armour, shield, sanctuary up and lost (effect.spell.lost.*).

## Spell sounds built 2026-12-24

Built on feat/spell-sounds-1224: 40 landings made by tools/sound_spells.py (reproduces the chosen wavs, bit-identical; none over 2.5 s), the carrier silent, one landing sound per spell (own, else group, else spell.land), lost armour, shield and sanctuary through effect.spell.lost.*. Python tests pass (test_spell_sounds_table, test_sound_levels, test_sound_catalogue). Not run: any Godot smoke test (spell_shots_smoke, spell_sounds_smoke updated unrun), the gate, the sounds pack push and data/store.json, listening in the game.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
