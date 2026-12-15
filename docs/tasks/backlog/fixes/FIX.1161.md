---
id: "FIX.1161"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
---

# FIX.1161 — Sound: Trigger spell touches from confirmed outcomes and reset the mix
## Goal and scope

User, 15 December 2026, [Sound review and original request](../../../plan/sound.md)

> And then start fixing & implementing

Follow up FEAT.581 spell touches with successful, resisted and interrupted events and disconnect. FEAT.581 spell touches. Preserve Notify bypass, master volume and limiting. Require typed evidence of success.

Fact and owner — sound.spell_touch · SpellTouches.touch and sound.mix · SoundMix.levels.

## Acceptance

- Document and replay the proof of success per named spell. Deduplicate confirmations. A failed, resisted or merely completed cast must not imply impact. Record missing upstream evidence.
- Clear all touches and immediately restore baseline on session end. Keep Notify unaffected during and after darkness.

## Validation

tests/spell_touches_smoke.gd, tests/spell_sounds_smoke.gd, tests/sound_mix_smoke.gd.

## Decisions and evidence

Darkness and hold completed with no impact. A direct darkness touch left a 1,800 Hz filter after forget. The master filter includes Notify.

## Handoff / resume

15 December 2026 CET · Reviewed on the audio paths shared with `1077bc3bf4`.
Open for implementation. Next action for Sound is to reproduce the acceptance cases above in the named checks.
