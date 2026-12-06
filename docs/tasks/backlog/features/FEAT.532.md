---
id: "FEAT.532"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "Sound"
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

## Handoff / resume

Updated: 2026-12-06 CET
Commit: none
Implemented: nothing
Validation: none
Next action: after FEAT.531
Blockers / unverified: none
