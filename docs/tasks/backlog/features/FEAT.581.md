---
id: "FEAT.581"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
---

# FEAT.581 — Spell sound touches on the buses: Elbereth cry, black breath ducking, darkness dulling, hold's silence
## Goal and scope

From FEAT.532's approved list (indemma-knowledge `readings/spell-sides-2026-12-06/design-fable.md`, the user 2026-12-06:
"I love fables list!"), not built with the spell one-shots because each needs a bus effect or a rule over time:
the Elbereth cry on a dispel evil's impact (at most one per 8 s per caster), black breath ducking ambience and music
3 dB for 2 s, darkness dulling the highs for 2 s, hold's clicks then half a second of near silence. Owner: the
`sound.world_source` row's `SpellSounds`; the ducking through `SoundMix`.

Fact and owner: new: sound.spell_touch, owner src/runtime/audio/spell_touches.gd:touch.

## Acceptance

- Black breath landing lowers music and ambience 3 dB for 2 s; darkness dulls the highs for 2 s; hold brings half a
  second of near silence after its clicks; the mix is as before afterwards; notifications are never touched.

## Validation

tests/spell_touches_smoke.gd; quick_gate; the user listens in game.

## Decisions and evidence

Built 2026-12-09 (branch feat/spell-touches-581): data/audio/spell_touches.json, SpellTouches, one low-pass on the
Master bus (off while open), SoundEngine.touch called by SpellSounds at a spell's impact. Fable's decisions (the user
away): the dulling sits on the Master bus (one filter; the notifications dull with it for those 2 s, their level
never changes); a touch plays for any such spell landing in sight, not only on the player. Left: the Elbereth cry on
dispel evil needs a voiced file that no CC0 pack has (a recorded or generated cry: the user's call).

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>
