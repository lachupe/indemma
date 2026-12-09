---
id: "FEAT.529"
kind: "feature"
status: "needs-verification"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
landed: "6c8db6de4303 2026-12-06"
asked_user: "2026-12-08 6c8db6de4303 df0fc0743ba2f85b the user decided 2026-12-08 to skip pictures for these tickets and take them to his acceptance page"
stage: "user"
branch: "feat/zone-music-529"
stage_note: "acceptance question (no test or picture can judge sound; rule tests pass): walking from one zone into another, does the music crossfade slowly (tens of seconds) and does Settings > Sound Music fade act on it? Open choices: the distance curve's shape and the -9 dB dulling at reach. Waits for the user's listen."
---

# FEAT.529 — Zone music: each area's track with slow crossfades

## User acceptance draft 2026-12-07

Prepared from the shots session's retake requests; awaiting a listen, with no acceptance verdict recorded.

- Walk from one area into another: the old track fades out and the new track fades in over several tens of seconds. Turn back during the fade: it turns back from its current levels.
- Change the Music slider and music on/off control: both act on the track. Mute silences it.
- Check the Music fade row in Settings > Sound and the music credit on the Zone card.

## Goal and scope

Parent: [FEAT.454](FEAT.454.md) (the concept, its catalogue data/audio/sound_catalogue.json and Fable's review of
2026-12-01, whose "Review corrections" hold unless this record or the 2026-12-06 refinement says otherwise).

The user, 2026-12-06 (verbatim): "Take over the big sound and music topic. Start with simple refinement, then fable
review, then introduction of the basic sound system,  setting entry, shortcut settings over minimap (mute, music on&off,
ambient on or off, volume) Then add music by freya, then ambient sounds of the room or small subzone or biome, then add
sound effect described by the room desc or obvious from descirption. Then add additional sounds in combat and outside:
* direct tell in case of idle * damage, heavy damage * swings, hits, casting, spells landing, damage on others. Do this
as directional sound. Sounds have sources, esp in fps"

Step 2. The music of each area: the 43 tracks of the zones pack (assets/zones/areas/KEY.mp3). The user says
"music by freya"; on record (FEAT.439, FEAT.454 decisions) the paintings are Freyja's and the music is Lewis
Buckingham's (CC BY-SA 4.0, credited in About and the release's attribution file).
- MusicPlayer: two players and a pure MusicFade (time passed in): a slow crossfade between areas (the user, 12-01:
  "several tens of seconds"), back into an area mid-fade turns back from where it is, no area fades out.
- The area from the map (catalogue.field(id, "area")); tracks by load() as ZoneBook does, looped in code.
- Worktrees get the mp3s: today a worktree's assets/zones/areas holds only the paintings.

Fact and owner: new: sound.area_track (which track an area plays), owner ZoneBook.music_path(); drawn check in the same branch

## Review 2026-12-06 (Fable, second: <storage>/ui/sound-review-fable-2.md)

These override the scope above where they differ.
- Cause corrected: the tracks are in no checkout and no release because data/release/zones.txt lists only the 43
  paintings, not because of worktree linking: add the tracks to the release set and tools/asset_census.py (+132 MB a
  release) (S2.1).
- ZoneBook.music_path() is the one owner of a track's path; load() as for the paintings, loop set in code (S2.3).
- MusicFade: two slots with levels, equal-power curve, time passed in; fade length 25 s, a setting (S2.4).
- The game has no About window: the credit (Lewis Buckingham, CC BY-SA 4.0) goes on the Zone card (S2.5).

## Acceptance

- Walking from one area into another fades the old track out and the new one in; the strip's music toggle and the
  Music slider act on it.
- MusicFade rule tests (A to B, back to A mid-fade, no area).

## Validation

Rule tests under the dummy audio driver; quick_gate; the user listens before the next step starts (FEAT.454).

## Decisions and evidence

The order of steps is the user's of 2026-12-06 (FEAT.454 "Refinement 2026-12-06").

## Decisions (Fable's, overnight 2026-12-06)

The user made Fable the decision maker while asleep (the user, verbatim: "Let fable be the lead, judge and designer. Use as
advisor, reviewer and decision maker."). Fable decided Q5: the zone music ships in the base release, no optional download;
deltas pay the 132 MB once per install, and an optional download would be a second delivery path. If the first download's
size ever matters, re-encode the 43 tracks. Recorded in <storage>/coordinator/FABLE-DECISIONS-1206.md.

## Handoff / resume

Updated: 2026-12-06 CET
Commit: none
Implemented: nothing
Validation: none
Next action: after FEAT.528
Blockers / unverified: none

Slice 1 (Sound, 2026-12-06, feat/zone-music-529): the zone music, built to the second review's S2.
- Data: data/release/zones.txt lists the 43 tracks (+132 MB a release, Fable's Q5: in the base release);
  tools/asset_census.py knows the track's use; ZoneBook.music_path(key) is the one owner of a track's path.
- MusicFade (pure, time passed in): two slots, equal-power gains, typed Order (load, stop); the wanted track rises at
  delta/fade, the others fall at the same rate; a third area mid-fade drops the quieter slot at the quick 2 s rate
  until free; a load that fails leaves the music as it is; places kept per track.
- MusicPlayer (src/runtime/audio/music_player.gd), the engine's child made in bind_contexts: reads body_view.body_room
  (never `current`), skips while the map loads, the track by MusicPlayer.track_of() (the one owner of fact
  sound.area_track: the area's ZoneBook key), the path through the typed `zones` port on Contexts.MapContext (the
  ZoneController's book); res:// tracks load threaded and are polled, looped in code; players from
  SoundEngine.stream_voice(bus) (the audio_player ratchet's one maker) on the Music bus; paused (stream_paused) while
  music is off or muted; nothing while the engine is silent.
- Settings: sound_music_fade, seconds, 25 by default, 10 to 60 (its own range); a "Music fade" row on Settings > Sound.
- Ratchet: tests/test_audio_no_game_text.py refuses patterns and quoted sentences in src/runtime/audio/ (ADR 0272
  decision 3).
- Tests: tests/music_fade_smoke.gd (S2.4's rules), tests/music_player_smoke.gd (the drawn check of sound.area_track).
- Credit (S2.5): the Zone card's credit line names the music (data/zones/zones.json, checked by tests/zones_smoke.gd).
- Unverified: the user's listen (no sound is heard in tests: the dummy audio driver).

### Licence 2026-12-06 (ADR 0274)
The user, asked by the Coordinator before landing (verbatim): "Yes, use it / I am ok to take the risk, while alpha testing
only." The CC BY-SA 4.0 tracks ship in the base release while the game is in alpha testing only; before any wider release
the licence goes back to the user.

## Retake 2026-12-07

The verifier could not answer from the pictures (tools/verify_tickets.py apply): no picture at all, and none can show it: each area's track and the slow crossfade are sound
Missing view: not a room picture: a listen walking from one zone into another (crossfade of tens of seconds, back mid-fade turns back), plus Settings > Sound 'Music fade' row and the Zone card's music credit

## Retake 2026-12-07

The verifier could not answer from the pictures (tools/verify_tickets.py apply): no: no picture (only ticket.md); zone music with slow crossfades is sound, which no room picture can show
Missing view: a listen walking from one area into another (crossfade of several tens of seconds; turning back mid-fade turns back from where it is); a picture of Settings > Sound with the 'Music fade' row and of the Zone card's music credit

## The user's answer on the open choices (2026-12-08)

Distance curve: logarithmic, based on distance, though "distance" is tricky indoors, outdoors and in miniatures (to settle with the sound owner). The -9 dB dulling at reach: keep it for now. Not yet built.

