---
id: "FEAT.581"
kind: "feature"
status: "needs-verification"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
landed: "745a13220eda 2026-12-10"
asked_user: "2026-12-16 745a13220eda 47461bdd4536a581 the user decided 2026-12-16: \"Yes, do as you said, close and put stuff on acceptance tab.\" (features and the board fixes to the acceptance page)"
stage: "user"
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

### The Elbereth cry (2026-12-09)

The user, on the candidates of the listening page: "Look for a voice, it should not be long, should not be full phrase,
may be something that reminds of? It is too long, dispel is fast." "I don't like any of them elbereth list. Let it be
something like organ alike sound, many voices and 2-3 sylables singing Something like Taddadaaa" "Incadence, not exact
letters" "First one, first half of it (raising voice, keep upper note lasting for a little bit). Add some variations.
organ, but not sync organ. Make it sound like multi voice organ and multi voie singing, all recorded in a chappel, with
a lot of reverberation, echo and ... epic!" "Take 6th, make it about 2/3 of the current length"

Built: tools/sound_choir.py makes the cry (eight women, eight men and a few organ pipes rising to a held chord, a
chapel's echo, 2.1 s); it ships as call/elbereth_1.ogg, the named row spell.dispel_evil, heard where dispel evil
sounds, in place of its group's sound, at most one every 8 s. Fable's decisions: a folder `call` with its own length
limit (2.2 s), because the spell folder's 1.5 s would cut the echo; one cry every 8 s over all casters, not per caster
(the catalogue's cooldown; two casters crying at once would be one sound anyway).
