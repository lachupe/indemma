---
id: "FEAT.529"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "Sound"
---

# FEAT.529 — Zone music: each area's track with slow crossfades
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
