---
id: "FEAT.530"
kind: "feature"
status: "needs-verification"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
landed: "c83ea1093ee5 2026-12-06"
asked_user: "2026-12-08 c83ea1093ee5 d128e632a51085a2 the user decided 2026-12-08 to skip pictures for these tickets and take them to his acceptance page"
stage: "user"
branch: "feat/ambience-beds-530"
stage_note: "acceptance question (sound; rule tests pass): does each room play a fitting ambience bed that changes with night and weather? Waits for the user's listen."
---

# FEAT.530 — Ambience beds: the sound of the room, its small subzone or its biome, with night and weather

## User acceptance draft 2026-12-07

Prepared from the shots session's retake request; awaiting a listen, with no acceptance verdict recorded.

- Walk field -> forest -> town -> indoors -> cave: listen for the bed changing over a few seconds. A catalogue fallback may supply the bed where the requested recording is still missing.
- At night, check the night loop; during rain or storm, check weather over the outdoor bed and muffled weather indoors.
- Change the Ambience slider and ambience on/off control: both act on the bed and weather. Mute silences them.

Missing recordings and the unimplemented neighbour-majority rule and thunder direction remain listed in the implementation notes; this listening draft does not mark them complete.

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

Slice 1 (Sound, 2026-12-06, feat/ambience-beds-530): the beds, built to the second review's S3 (no bake).
- Table: tools/readings_sound.py reads data/world/readings (30,001 rooms, rr-6) and writes data/audio/room_sounds.json.gz
  (136 KB): `rooms` (portable key -> bed, every read room), `terrain` (MMapper terrain -> bed, the biome), `default`,
  and `inputs` (the readings' file count and sha256, rooms, keys read twice). Rerun it after the readings change. The
  storage census (938 stale fp: keys) is replaced, not shipped. Nothing under bake/, src/shared/ or data/overlays/.
- Deviation from S3.3: no `spaces` section. A Space's rooms are known only at load (MapLayout's frames), so BedChoice
  takes the bed two thirds of the Space's read rooms share from the same `rooms` rows, once per Space and map.
- Owner of fact sound.bed: BedChoice.bed_of() (src/runtime/audio/bed_choice.gd): the room's row, else its Space's
  shared bed, else its terrain's, else the default; an `open_air` bed never in a room MapPresentation.is_indoor() calls
  indoors (bed.indoors; under rock or cave terrain bed.cave).
- Catalogue (data/audio/sound_catalogue.json): files, status chosen, source page and licence per bed; `fallback`
  (followed until an id has files, else silence: inn -> indoors -> silence, town -> field, shore -> hills, mine ->
  cave, elven forest -> forest, storm -> rain), `open_air`, `roofed`, `<bed>.night` (field's chosen; forest, hills,
  marsh fall back to it). weather.wind dropped (no live source, S3.3).
- Files: the new store pack `sounds` (assets/sounds, 25 files, 8.8 MB, whole in the release: no list), made by
  tools/sound_loops.py from keep/audio-libraries (CC0, OpenGameArt): 12 Ogg loops, field recordings cut to 90 s with
  the tail blended into the head; provenance row opengameart-cc0-ambience, assets/sounds/LICENSE.md per file.
  Still wanted (the user's call to fetch): inn and town murmur, room tone (indoors), surf, thunder, crows, picks,
  snow hush, a lighter elven wood, owls.
- Player: LoopVoices (src/runtime/audio/loop_voices.gd) is the two-voice crossfade (MusicFade) taken out of MusicPlayer,
  now used by the music and the beds alike. BedPlayer (made by SoundEngine.bind_contexts) has four layers: the bed, its
  night loop (sin/cos of WorldClock.daylight(), the day half on beds that have a night), the weather on Ambience where
  WeatherState.exposed, and on a roofed bed the weather on the new AmbienceMuffled bus (low-pass 900 Hz, -9 dB, sent to
  Ambience). Fade: the catalogue's fade_s (5 s). Paused while ambience is off or muted; nothing while the engine is silent.
- Not done (S3.3): the majority over the rooms one exit away against flapping at an edge; thunder's direction.
- Tests: tests/bed_player_smoke.gd (fast, 30 checks: fallback, room > Space > terrain > default, indoor and under rock,
  night and weather mixes, the file on the Ambience bus after the fade, the crossfade, ambience off pauses, silent
  plays nothing), tests/test_readings_sound.py; music_player_smoke follows LoopVoices.

## Retake 2026-12-07

The verifier could not answer from the pictures (tools/verify_tickets.py apply): no: no picture (only ticket.md); ambience beds by room/subzone/biome with night and weather are sound, which no room picture can show
Missing view: a listen: walk field -> forest -> town -> indoors -> cave, the bed changing with a few seconds' crossfade; the night loop at #hour 22; rain/storm over the bed outdoors and muffled indoors
