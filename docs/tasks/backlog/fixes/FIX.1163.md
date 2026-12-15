---
id: "FIX.1163"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
---

# FIX.1163 — Sound: Keep authored bearings and use consistent room audibility
## Goal and scope

User, 15 December 2026, [Sound review and original request](../../../plan/sound.md)

> And then start fixing & implementing

Keep authored bearings, align room hearing, distance, streaming and reverb. Keep diffuse calls random and zone music body-based. Record any changed hearing rule before shipping it.

Fact and owner — sound.points · PointSounds.chosen, sound.acoustics · RoomAcoustics.class_of and sound.distance · SoundMix.heard.

## Acceptance

- Keep known sides. Test door state and floor from both sides of a smithy in first and third person. Define ghost versus body hearing and avoid duplicate sources.
- Use stable sky data and invalidate on map change. Verify identical distance gain and filtering for moving points and shots.

## Validation

tests/point_sounds_smoke.gd, tests/room_acoustics_smoke.gd, tests/fight_sounds_smoke.gd.

## Decisions and evidence

53 playable calls lose their side. Markers and written rooms disagree on reach. Neighbour order wins for place beds. Late views can cache open sky and shots sample distance once.

## Handoff / resume

15 December 2026 CET · Reviewed on the audio paths shared with `1077bc3bf4`.
Open for implementation. Next action for Sound is to reproduce the acceptance cases above in the named checks.
