---
id: "FEAT.528"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "Sound"
---

# FEAT.528 — Sound engine: buses, listener at the body, Settings > Sound, and the sound strip over the minimap (mute, music, ambience, volume)
## Goal and scope

Parent: [FEAT.454](FEAT.454.md) (the concept, its catalogue data/audio/sound_catalogue.json and Fable's review of
2026-12-01, whose "Review corrections" hold unless this record or the 2026-12-06 refinement says otherwise).

The user, 2026-12-06 (verbatim): "Take over the big sound and music topic. Start with simple refinement, then fable
review, then introduction of the basic sound system,  setting entry, shortcut settings over minimap (mute, music on&off,
ambient on or off, volume) Then add music by freya, then ambient sounds of the room or small subzone or biome, then add
sound effect described by the room desc or obvious from descirption. Then add additional sounds in combat and outside:
* direct tell in case of idle * damage, heavy damage * swings, hits, casting, spells landing, damage on others. Do this
as directional sound. Sounds have sources, esp in fps"

Step 1 of the user's order. The engine with nothing loud in it yet, and the player's controls:
- src/runtime/audio/ (features layer): SoundCatalogue, a pure SoundMix (levels, mutes, ducks: time passed in), the
  SoundEngine node (buses Master > Music, Ambience, World (+ its room buses), Notify, made from code idempotently; a pool
  of 3D players; limiters on World and Master), reached as a typed member of Contexts.UiContext; lower layers reach it
  by signals only.
- The listener at the character, turned with the view; in first person it is the eyes (the user: "Sounds have
  sources, esp in fps").
- Settings > Sound (a new SettingsWindow tab): Master, Music, Ambience, Effects, Notify sliders, mute; stored like the
  graphics settings.
- The sound strip over the minimap (the user: "shortcut settings over minimap (mute, music on&off, ambient on or off,
  volume)"): four small controls on the minimap's top edge (mute, music on/off, ambience on/off, master volume), the
  same settings as the Sound tab, one store.
- Two ratchets from the first commit: AudioStreamPlayer creation and AudioServer writes only inside src/runtime/audio/.

Fact and owner: new: sound.mix (the bus levels and mutes heard), owner SoundMix" adds the row>

## Acceptance

- Settings > Sound and the strip change the same stored values; a change shows in both at once and survives a restart.
- Mute silences every bus; music off and ambience off silence only theirs; the volume slider moves Master.
- Headless rule tests on SoundMix (levels, mutes, idempotent buses) under the dummy audio driver; the two ratchets.

## Validation

Rule tests under the dummy audio driver; quick_gate; the user listens before the next step starts (FEAT.454).

## Decisions and evidence

The order of steps is the user's of 2026-12-06 (FEAT.454 "Refinement 2026-12-06").

## Handoff / resume

Updated: 2026-12-06 CET
Commit: none
Implemented: nothing
Validation: none
Next action: build it after the Fable review of the refinement
Blockers / unverified: none
