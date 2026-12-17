---
id: "FIX.1158"
kind: "fix"
status: "needs-verification"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "2ce6f891df41 2026-12-15"
asked_user: "2026-12-16 2ce6f891df41 08e5e8e4c1f278a2 the user decided 2026-12-16: \"put all fixes and mapedits together to acceptance tool (board i guess), if there are rooms where I can see it\""
stage: "user"
branch: "fix/sound-pool-dec15"
---

# FIX.1158 — Sound: keep the caster and target distinct for incoming spell direction and impact
## Goal and scope

User, 15 December 2026, [Sound review and original request](../../../plan/sound.md)

> And then start fixing & implementing

Replay a fireball through the combat feed and inspect carrier and impact voices. ADR 0275 keeps spell and voice selection with their existing owners. Preserve visual priority and the cue timeline.

Fact and owner — fx.event_look · FxPlayer.play and sound.world_source · SpellSounds.moment_shots.

## Acceptance

- Send independent caster and target roles through the cue, even without figures. Centre the player's cast and place a visible opponent's flight at the caster at −6 dB.
- Centre a hit on the player with one extra received sound. Keep outgoing and third-party impacts at the victim. Check self, unknown and unseen cases with effects on and off.

## Validation

tests/spell_sounds_smoke.gd, tests/spell_shots_smoke.gd, tests/fight_sounds_smoke.gd.

## Decisions and evidence

An orc fireball played centred at 0 dB with no received thump. Either participant set the caster flag. The synthetic test sent a combination the real feed never produced.

## Handoff / resume

15 December 2026 CET · Reviewed on the audio paths shared with `1077bc3bf4`.
The cue now carries independent roles, position availability and whether it flew. SpellSounds reads
those facts without querying a player node or retaining a second history of projectiles.
Incoming hits carry a thump. Self casts and beneficial affects do not. Unknown origins stay centred.
The spell shots smoke passed 108 checks including ten combat-feed cases in full and off modes.
The ownership check caught a CombatFeed reference in FxPlayer. CombatDirector now supplies both
roles and the effects layer only carries them. All 30 ownership tests passed after the move. The combined gate passed and the fix landed in `0e9b5ae260`. Live listening remains open.
