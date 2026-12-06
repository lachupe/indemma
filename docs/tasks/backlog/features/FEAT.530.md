---
id: "FEAT.530"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "Sound"
---

# FEAT.530 — Ambience beds: the sound of the room, its small subzone or its biome, with night and weather
## Goal and scope

Parent: [FEAT.454](FEAT.454.md) (the concept, its catalogue data/audio/sound_catalogue.json and Fable's review of
2026-12-01, whose "Review corrections" hold unless this record or the 2026-12-06 refinement says otherwise).

The user, 2026-12-06 (verbatim): "Take over the big sound and music topic. Start with simple refinement, then fable
review, then introduction of the basic sound system,  setting entry, shortcut settings over minimap (mute, music on&off,
ambient on or off, volume) Then add music by freya, then ambient sounds of the room or small subzone or biome, then add
sound effect described by the room desc or obvious from descirption. Then add additional sounds in combat and outside:
* direct tell in case of idle * damage, heavy damage * swings, hits, casting, spells landing, damage on others. Do this
as directional sound. Sounds have sources, esp in fps"

Step 3. The bed under everything (the user: "ambient sounds of the room or small subzone or biome"): one loop per
kind of land or place (field, forest, dark forest, hills, mountain, snow, marsh, shore, wasteland, ruin, town, indoors,
inn, cave, mine, tomb ...), chosen for the room from the most specific knowledge there is: the room's own reading, else
its small subzone, else its biome (terrain); night and weather over it (rain, storm, snow from WeatherState.sky,
muffled indoors). A few seconds' crossfade when the bed changes.

Fact and owner: new: sound.bed (which bed a room plays), one owner in src/runtime/audio/ (room > Space > terrain); drawn check in the same branch

## Review 2026-12-06 (Fable, second: <storage>/ui/sound-review-fable-2.md)

These override the scope above where they differ.
- No bake: a repo tool writes data/audio/room_sounds.json.gz from the readings; the client picks room > Space >
  terrain. Never an overlay layer or src/shared/ code, which are bake inputs (S3.2).
- The census in storage has 938 stale fp: keys: remake it with the repo tool (S3.2).

## Acceptance

- Every room has a bed by the rule room > subzone > biome; the rule is tested, never which room has which bed.
- The ambience toggle and slider act on it; night and weather change it.

## Validation

Rule tests under the dummy audio driver; quick_gate; the user listens before the next step starts (FEAT.454).

## Decisions and evidence

The order of steps is the user's of 2026-12-06 (FEAT.454 "Refinement 2026-12-06").

## Handoff / resume

Updated: 2026-12-06 CET
Commit: none
Implemented: nothing
Validation: none
Next action: after FEAT.529
Blockers / unverified: none
