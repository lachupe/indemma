---
id: "FIX.1161"
kind: "fix"
status: "needs-verification"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "e86149bcaa37 2026-12-15"
asked_user: "2026-12-16 e86149bcaa37 3c4bf7c3bdfc8dfc the user decided 2026-12-16: \"put all fixes and mapedits together to acceptance tool (board i guess), if there are rooms where I can see it\""
stage: "user"
branch: "fix/sound-touch-dec15"
---

# FIX.1161 — Sound: Trigger spell touches from confirmed outcomes and reset the mix
## Goal and scope

User, 15 December 2026, [Sound review and original request](../../../plan/sound.md)

> And then start fixing & implementing

> Continue

Follow up FEAT.581 spell touches with successful, resisted and interrupted events and disconnect. FEAT.581 spell touches. Preserve Notify bypass, master volume and limiting. Require typed evidence of success.

Fact and owner — sound.spell_touch · SpellTouches.touch and sound.mix · SoundMix.levels.

## Acceptance

- Document and replay the proof of success per named spell. Deduplicate confirmations. A failed, resisted or merely completed cast must not imply impact. Record missing upstream evidence.
- Clear all touches and immediately restore baseline on session end. Keep Notify unaffected during and after darkness.

## Validation

tests/spell_touches_smoke.gd, tests/spell_sounds_smoke.gd, tests/sound_mix_smoke.gd.

## Decisions and evidence

Darkness and hold completed with no impact. A direct darkness touch left a 1,800 Hz filter after forget. The master filter includes Notify.

15 December 2026 · [FEAT.117, missed casts and local light](../features/FEAT.117.md#local-darkness-when-the-cast-was-missed)
records the user's arrival case. Test that a prompt change to `o` or a reconnect snapshot never
replays the darkness impact. An already dark room needs the right lighting even without a cast event.

## Handoff / resume

15 December 2026 CET · Reviewed on the audio paths shared with `1077bc3bf4`.
On the client, the Game bus sits under Master. Music, World and Ambience pass through Game.
Notify goes directly to Master. SoundEngine.forget clears pending and active touches before reapplying
the current settings. This follows FEAT.581's untouched notification criterion over its initial implementation note.

The [coverage table](../../../plan/sound.md#4-a-spell-can-have-a-recipe-and-no-path-to-trigger-it)
records the accepted event for each spell. SpellTouches uses the exact FxPlayer cue at impact and
ignores a second delivery of the same active serial. No cast timer or second text reader is involved.
The shared library's mumetext CombatLines.cpp emits a targetless black breath hit but has no specific
success reports for darkness or hold. WeatherLines.cpp reports world darkness. A paralysis affect has
no spell attribution. The two explicit affect-up cases are synthetic until the shared parser has evidence.

Headless checks passed on the branch with 46 mix checks and 662 spell checks, including completed,
broken and refused casts, missed attacks, resisted effects and notification routing. A failed cast
changing the mix was not reproduced. The disconnect leak was real. Live listening remains open.
Check a tell during black breath and the baseline on reconnection. Verify the other spells in play
once the named confirmations exist upstream.
