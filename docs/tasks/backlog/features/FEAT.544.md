---
id: "FEAT.544"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
landed: "c9538ed978ea 2026-12-18"
stage: "shots"
branch: "feat/player-sounds-1217"
stage_note: "landed 2026-12-18; next: python3 tools/verify_tickets.py capture --queue, a verifier's verdicts, apply"
---

# FEAT.544 — Player sounds and music: a sounds folder that overrides catalogue sounds by name and adds the player's own
## Goal and scope

Parent: [FEAT.454](FEAT.454.md) step 6 (players' own sound files; the user then: "Not at the beginning at least").
The user, 2026-12-06 (verbatim): "How can the player adf hos oen music and sounds?" and "Adf a ticket for adding and
overriding music and sounds by player".

One owner of "which file a sound id plays" (SoundCatalogue.playable()/path_of()), one more place to look; no second system:
1. **Override by name.** A file in `user://sounds/` named after a catalogue id (`pt.forge.ogg`, `bed.forest.ogg`,
   `spell.fire.ogg`, `cast.orc.ogg`, `note.level_up.ogg`) plays instead of the game's; order: the player's file, the
   game's file, the id's fallback chain. Placement, bus, reach, voice budgets and fades stay the catalogue's.
2. **Music.** `user://sounds/music.zone/<zone key>.mp3|ogg` replaces that zone's track; `music.default` fills zones with
   none; a Settings > Sound choice: the game's music, mine first, or none.
3. **New ids.** A file with a new name (`my.alarm.ogg`) becomes a playable id on the bus the player picks (effects or
   notify, a sidecar or a Settings row), for `#audio {play} {my.alarm}` and later `#sound {PATTERN} {ID}` (FEAT.456) and
   `#event` rules (FEAT.541); same budgets and caps as command sounds.
4. **Seeing and reloading.** `#audio {list}` marks the player's files; `#audio {reload}` reads the folder again; Settings >
   Sound has "Open my sounds folder".
5. **Formats.** Ogg Vorbis, MP3, WAV, read at runtime off the main thread (as the zone music, Fable review 4 P9); a file
   that will not read is reported once, the game's sound plays.
Nothing the player adds is shipped or uploaded; licences are the player's.

Fact and owner: sound.file (which file an id plays: the player's, the game's, the fallback's), owner SoundCatalogue; new row with a drawn check.

## Acceptance

- A player's `pt.forge.ogg` is heard at the forge, placed and faded as the game's; removing it brings the game's back after `#audio {reload}`.
- A zone track in the folder replaces that zone's music; "none" silences music without muting the bus.
- `#audio {play} {my.alarm}` plays a new file; `#audio {list}` shows which ids are the player's.
- Rule tests on a made folder (override order, new id, unreadable file, music choice); no test reads a real user folder.

## Validation

Rule tests under the dummy audio driver; quick_gate; the user's try with a file of their own.

## Decisions and evidence

After FEAT.532 (fight and spell sounds), so the ids it overrides exist. Design sketched by the Sound session 2026-12-06 in
answer to the user; Fable may review before the build.

## Handoff / resume

Updated: 2026-12-19 CET (agy-ea3b)
Commit: 96a79da5df (feat/544-player-sounds-followups-1219 landed in nobake1219f; initial branch feat/player-sounds-1217)
Implemented: all five parts plus runtime follow-ups. Override by name in `SoundCatalogue.resolve` (fact `sound.file`), `PlayerSounds` reads
`user://sounds`; one shared catalogue on `SoundEngine.catalogue()`; ogg/mp3/wav read off the main thread in
`SoundEngine.read_audio` (the MP3-only read in `LoopVoices` removed), an unreadable file warned once and the game's
plays; `#audio {reload}`, `#audio {list}` marks "your file"; Settings › Sound & Alerts: "Music played" (the game's,
mine first, none), "New sounds" bus (effects, notify) and "Open my sounds folder". The bus is a Settings row only, no
sidecar file. Follow-up `96a79da5df` fixed `ShotVoices` first-read async arrival (with fallback and reload cancel), kept
shared `music.default` continuous across zone changes, added `SoundEngine.drain_reads()` on `NOTIFICATION_PREDELETE`,
and re-routed already-playing `CommandVoices`/`ShotVoices` voices on `OWN_BUS` change.
Validation: tests/player_sounds_smoke.gd (including first-read shots, shared default music, live OWN_BUS rebus, synthetic MP3 decode, pending-read shutdown); audio, music, point, bed, settings and mix smokes pass.
Next action: the user's try with a file of their own (pt.forge.ogg at the forge).
Review fixes: a player file that fails to read is marked in `PlayerSounds.broken` and no lookup offers it again
until `#audio {reload}` (resolve, path_of, paths_of and the music's zone and default tracks alike); a failed read
re-picks at once (`SoundEngine.fell_back`), so the game's sound or track plays on the first try for commands, beds,
points and music; a read begun before a reload marks only the folder it was asked from; a looped player WAV gets its
loop end.
Blockers / unverified: awaits the user's live try with a custom sound file.
