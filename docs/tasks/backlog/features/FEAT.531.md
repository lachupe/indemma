---
id: "FEAT.531"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "Sound"
---

# FEAT.531 — Room-word sounds: what a room's description names sounds from where it is (water, fire, forge, bells, birds)
## Goal and scope

Parent: [FEAT.454](FEAT.454.md) (the concept, its catalogue data/audio/sound_catalogue.json and Fable's review of
2026-12-01, whose "Review corrections" hold unless this record or the 2026-12-06 refinement says otherwise).

The user, 2026-12-06 (verbatim): "Take over the big sound and music topic. Start with simple refinement, then fable
review, then introduction of the basic sound system,  setting entry, shortcut settings over minimap (mute, music on&off,
ambient on or off, volume) Then add music by freya, then ambient sounds of the room or small subzone or biome, then add
sound effect described by the room desc or obvious from descirption. Then add additional sounds in combat and outside:
* direct tell in case of idle * damage, heavy damage * swings, hits, casting, spells landing, damage on others. Do this
as directional sound. Sounds have sources, esp in fps"

Step 4. Sounds the room's words name or make obvious (the user: "sound effect described by the room desc or
obvious from descirption"; 12-01: "Dripping water also has sound for example, even if it is mentioned and used as
visual effect"): water by its current, waterfalls, drips, fires, torches, forges, mills, bells, birds, wolves. Each
sounds from its source's place in the room (3D), a looped one from the nearest source only, random calls round the
listener; heard faintly from the next room.

Fact and owner: new: sound.points (what a room sounds of and where), one owner in src/runtime/audio/; drawn check in the same branch

## Review 2026-12-06 (Fable, second: <storage>/ui/sound-review-fable-2.md)

These override the scope above where they differ.
- A drawn source (FireView, Waterfalls, PlaceParticles, lamps) marks its node with a group; the sound sits there,
  with no upward call from the drawers (S4.1, S4.2).
- Undrawn sources come from the table, placed by the reading's side (S4.3).
- Budget: 6 looped voices (one per id, nearest source) + 2 call voices (S4.4).

## Acceptance

- A room whose words name a waterfall, a forge or dripping water sounds of it from where it stands; walking past
  it moves the sound left to right.
- The reading rule is tested on made words, never on map rooms.

## Validation

Rule tests under the dummy audio driver; quick_gate; the user listens before the next step starts (FEAT.454).

## Decisions and evidence

The order of steps is the user's of 2026-12-06 (FEAT.454 "Refinement 2026-12-06").

## Handoff / resume

Updated: 2026-12-06 CET
Commit: none
Implemented: nothing
Validation: none
Next action: after FEAT.530
Blockers / unverified: none
