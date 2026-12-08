---
id: "FEAT.531"
kind: "feature"
status: "needs-verification"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
landed: "3ee6c8501ab8 2026-12-06"
asked_user: "2026-12-08 3ee6c8501ab8 f418d20bc9097296 the user decided 2026-12-08 to skip pictures for these tickets and take them to his acceptance page"
stage: "user"
branch: "feat/room-sounds-531"
stage_note: "acceptance question (sound; rule tests pass): does a waterfall, forge or bell sound from where it stands and pan as you walk past? Open choices: the distance curve's shape and the -9 dB dulling at reach. Waits for the user's listen."
---

# FEAT.531 — Room-word sounds: what a room's description names sounds from where it is (water, fire, forge, bells, birds)

## User acceptance draft 2026-12-07

Prepared from the shots session's retake request; awaiting a listen, with no acceptance verdict recorded.

- Visit rooms whose words name a waterfall, a forge and bells: each sound comes from its source's place in the room.
- Turn the camera: the sound's side follows its source. From the next room, listen for it more faintly, within its reach.
- Switch ambience off: room sounds stop; switch it on again and adjust the Ambience slider to check their level.

The missing recordings and unfinished sound behaviour in the implementation notes remain open; the examples above use the sounds the record lists as supplied.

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

Slice 1 (Sound, 2026-12-06, feat/room-sounds-531): room-word sounds from their sources, built to the second review's S4.
- Table: tools/readings_sound.py `points_of()` adds `points` to data/audio/room_sounds.json.gz (portable key -> rows
  [sound id, side, faint|loud]): the readings' stated sounds (`ambience.sound` source, side, loudness), water read but
  not stated (by its kind and current, side from `water.where`), and the obvious ones a place names (smithy and forge:
  forge; mill: creaking; inn and tavern: tavern). 6,383 rooms; the table grew from 136 to 174 KB.
- Drawn sources (S4.1, S4.2): src/runtime/core/sound_marks.gd holds the group names (the sound ids) and which FireView
  kind, word lamp kind and particle family is which; FireView.build(), MapRoomView.build_lamp(), PlaceParticles
  .emitter_of() add their node to its group, Waterfalls.draw_fall() adds a `Sound` node at the fall's face. No call
  into audio (facts forbid on PointSounds in world, rooms, bodies, render). Drawn ids never enter the table.
- Deviation from S4.1: running water is not a drawn mark. WaterReaches builds one mesh per 8-cell chunk, no node per
  stream, so its node gives no place; stream, fast water, rapids, lapping and trickle come from the table, placed by
  side like the other undrawn sounds.
- Owner of fact sound.points: PointSounds (src/runtime/audio/point_sounds.gd, made by SoundEngine.bind_contexts):
  re-picks on a room change and twice a second; sources are the marked nodes and the table rows of the body's room
  and rooms two exits out (centre of the room moved 5.6 towards the side, above +4, below -2, around the middle, at
  head height); per id the nearest within reach (a fallback id shares its voice), six looped at most by gain at the
  listener; a move glides over 0.3 s, a change fades over 1 s. Calls (bells, rockfall, chains, woodcutting...) play a
  random file of the id 6 to 14 from the listener every interval_s while the body's room or a next room has the row,
  two at once. 3D players from SoundEngine.spot_voice() on the Ambience bus (distance low-pass 5 kHz); silent engine
  plays nothing; mute and levels are the buses'.
- Catalogue: pt.* now `emitter` nearest|calls, `unit_size`, `max_distance` (loud doubles both), `interval_s` for
  calls, bus world, `_points` describes it.
- Files: 23 mono Ogg under assets/sounds/points (1.3 MB, store pack sounds), tools/sound_loops.py recipes from
  keep/audio-libraries (OpenGameArt and Kenney, CC0): stream, lapping, fast water, rapids, waterfall, trickle, drips,
  bubbling (lava falls back to it), insects, forge and picks laid out from Kenney's hits, creaking, far footsteps
  (marching falls back), bells, rockfall, chains, woodcutting; wind gusts reuse the bare-wind bed. Provenance row
  cc0-room-word-sounds, assets/sounds/LICENSE.md per file.
- Still wanted (silence): fire and torch crackle, birds, wolves, frogs, voices and tavern, echoes, hum, rumble, hiss,
  bats, squeaks, scratching, screech, sheep, animals, wings, leaves, rustling, snoring, whispers.
- Not done: the loud point ducking its bed (S4.4); a call's own random pitch.
- Tests: tests/point_sounds_smoke.gd (fast: side placement, nearest of three, two ids two voices, reach and loud,
  fallback, seventh id dropped, calls' bearing and interval, a marked node's place on the Ambience bus and the move to the
  next nearest, fade out of reach, silent), tests/test_readings_sound.py (the reading rule on made words, drawn ids
  never in the table, every pt.* entry's fields).

### Decision 2026-12-06 (the Sound session, on Fable's review S4): room sounds on the Ambience bus
The brief said World; Fable's review puts point sounds on Ambience, and the user's "ambient on or off" should silence a
waterfall too. The voices and every pt.* entry are on Ambience; the Effects slider (World) keeps the fight and world sounds.

Slice 2 (Sound, 2026-12-06, feat/room-sounds-531): Fable's fourth review (<storage>/ui/sound-review-fable-4.md), Build
next step 1: P1, P2, P4, P3, P6 before the user's first listen.
- P1 heard rooms: one rule for marks and rows, PointSounds.hears(): a room is heard when it is reached by exits within
  two rooms or stands on the body's storey of its frame; a mark also only while `is_visible_in_tree()` (hidden lamps,
  storeys, rooms not shown are silent). A mark's room is MapWindow.room_of(node): the room its drawer names through
  SoundMarks.mark(node, group, room) (lamps, particles, waterfalls), else the MapRoomView it is built under, else the
  body's room for a figure's or a thing's fire. No plain-distance pick through a floor.
- P2 areas: a table row is its room's drawn rectangle (window.placement, so the room's size and a miniature's scale),
  a side word its half, a corner word its quarter, above and below lifted at the room's scale; the voice sounds from
  the point nearest the ear, followed every frame (at the ear inside the room). INSET, place_of and RoomLamps.FROM left
  the audio; the 0.3 s glide stays for marks.
- P4 one curve: SoundMix.heard(unit, reach, distance) (whole within unit_size, unit/distance, tapering to 0 at
  max_distance) is the gain for ranking and volume (new fact sound.distance). SoundEngine.spot_voice() turns Godot's
  model off (ATTENUATION_DISABLED, max_distance 0, max_db 0); the high shelf is set each frame by SoundMix.shelf_db()
  so it equals the distance's dulling (-9 dB at the reach) whatever the fade and gain_db.
- P3: a call lies between its entry's unit_size and half its max_distance (doubled when loud); CALL_NEAR/FAR deleted.
- P6: Source keeps the asked id (reach, gain) and the playing id (file); loops and calls.
- Godot 4.7.2 checked in scene/3d/audio_stream_player_3d.cpp: the linear taper to max_distance, max_db +3 default and
  the shelf following the whole gain incl. volume_db are as the review says; with ATTENUATION_DISABLED the shelf still
  follows volume_db, hence shelf_db().
- Also (the user via the coordinator): Settings › Sound ticks for Effects and Notifications (sound_effects_on,
  sound_notify_on: mute World and Notify in SoundMix.levels), `#audio {mute|unmute} {effects|notify}`; the #audio loop
  help and refusal say up to 4 sounds loop at once, each until #audio {stop}.
- Tests: point_sounds_smoke (heard rooms on made storeys and exits, hidden node silent, areas on made rectangles, one
  curve, players' attenuation off, call reach, fallback reach), sound_mix_smoke (effects/notify off), audio_command_smoke
  (mute effects|notify).

## Retake 2026-12-07

The verifier could not answer from the pictures (tools/verify_tickets.py apply): no: no picture (only ticket.md); room-word sounds (water, fire, forge, bells, birds) placed at their source are sound, which no room picture can show
Missing view: a listen in rooms whose words name a waterfall, a forge and bells: each heard from its place in the room (turn the camera, the side follows), faint from the next room, silenced by ambient off

## The user's answer on the open choices (2026-12-08)

Distance curve: logarithmic, based on distance, though "distance" is tricky indoors, outdoors and in miniatures (to settle with the sound owner). The -9 dB dulling at reach: keep it for now. Not yet built.

