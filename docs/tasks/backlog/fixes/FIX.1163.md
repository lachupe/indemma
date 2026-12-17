---
id: "FIX.1163"
kind: "fix"
status: "needs-verification"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "b34305bf7466 2026-12-15"
asked_user: "2026-12-16 b34305bf7466 378b1c9b8fc05f6a the user decided 2026-12-16: \"put all fixes and mapedits together to acceptance tool (board i guess), if there are rooms where I can see it\""
stage: "user"
branch: "fix/sound-space-dec15"
---

# FIX.1163 — Sound: Keep authored bearings and use consistent room audibility
## Goal and scope

User, 15 December 2026, [Sound review and original request](../../../plan/sound.md)

> And then start fixing & implementing

> Ok, continue with FIX.1163 — spatial direction, room audibility, distance and reverb consistency. Land your work.

Keep authored bearings, align room hearing, distance, streaming and reverb. Keep diffuse calls random and zone music body-based. Record any changed hearing rule before shipping it.

Fact and owner — sound.hearing · RoomHearing.reached, sound.points · PointSounds.chosen, sound.acoustics · RoomAcoustics.class_of and sound.distance · SoundMix.heard.

## Acceptance

- Keep known sides. Test door state and floor from both sides of a smithy in first and third person. Define ghost versus body hearing and avoid duplicate sources.
- Use stable sky data and invalidate on map change. Verify identical distance gain and filtering for moving points and shots.

## Validation

Six focused headless suites passed 304 checks. Place beds (61) exercise both door faces from first and third person, an interrupted bell, a floor, peeking and competing neighbours. Point sounds (53) cover named sides, height, deduplication and reach. Room acoustics (37) cover late views, changed maps and replaced room rows. Fight sounds (113) compare moving points and shots. Zone music (10) stays with the body while peeking. Bed stingers (30) keep diffuse bearings.
Sixteen Python checks passed across tests.test_readings_sound, tests.test_audio_no_game_text and tests.test_sound_catalogue, including the named forge versus smithy exclusion.

## Decisions and evidence

53 playable calls lose their side. Markers and written rooms disagree on reach. Neighbour order wins for place beds. Late views can cache open sky and shots sample distance once.

## Handoff / resume

15 December 2026 CET · Reviewed on the audio paths shared with `1077bc3bf4`.
Sound reproduced the failures with a closed smithy, a roofed room without its view and a placed parry. Moving the listener from two to eighteen units left gain unchanged. After the fix the closed door excludes the smithy, the room has indoor reverb and the parry falls by 17.34 dB with a distance shelf.

[ADR 0380](../../../adr/0380-local-sound-and-reverb-follow-the-listener-through-known-open-exits.md) records the listener, floor, door and distance choices. Unknown mapped doors count as shut. Room ambience remains centred. The hearing rule applies to mapped sources. Combat events carry positions and use the shared distance curve. A door change is sampled within half a second and existing fades still apply.

Sound owns the listening check on the [offline route](../../../plan/sound.md). Automated checks inspect routing, positions, gain, filter and playback. Live listening remains open.
