---
id: "FIX.1162"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
---

# FIX.1162 — Sound: Finish failed sound loads and bound command playback
## Goal and scope

User, 15 December 2026, [Sound review and original request](../../../plan/sound.md)

> And then start fixing & implementing

Complete every playback request, including missing assets, and bound commands. Preserve the four-loop command limit, compatible fallbacks and ZoneBook area playback. Keep changes scoped to audio.

Fact and owner — sound.command · AudioCommand.run and sound.points · PointSounds.chosen.

## Acceptance

- Distinguish dynamic music, silence, missing and playable resources. Resolve each request once on success, failure or cancellation. Ignore stale callbacks after stop.
- Bound one-shots and release failed slots. Report a bad ID once. Exercise invalid files, missing packs and a valid zone change.

## Validation

tests/audio_command_smoke.gd, tests/point_sounds_smoke.gd.

## Decisions and evidence

The dynamic music.zone placeholder stranded a pending command. A missing call can lose one of two slots. Repeated one-shots are unbounded.

## Handoff / resume

15 December 2026 CET · Reviewed on the audio paths shared with `1077bc3bf4`.
Open for implementation. Next action for Sound is to reproduce the acceptance cases above in the named checks.
