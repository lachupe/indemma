---
id: "FEAT.584"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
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
