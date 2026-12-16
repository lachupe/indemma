---
id: "FIX.1162"
kind: "fix"
status: "needs-verification"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "55a0497644b2 2026-12-15"
asked_user: "2026-12-16 55a0497644b2 c2f746b18e0e32a4 the user decided 2026-12-16: \"put all fixes and mapedits together to acceptance tool (board i guess), if there are rooms where I can see it\""
stage: "user"
branch: "fix/sound-assets-dec15"
---

# FIX.1162 — Sound: Finish failed sound loads and bound command playback
## Goal and scope

User, 15 December 2026, [Sound review and original request](../../../plan/sound.md)

> And then start fixing & implementing

> Ok, continue with the sound system fixes. Missing files and playback limits next.

Complete every playback request, including missing assets, and bound commands. Preserve the four-loop command limit, compatible fallbacks and ZoneBook area playback. Keep changes scoped to audio.

Fact and owner — sound.load · SoundEngine.read_audio, sound.command · AudioCommand.run and sound.points · PointSounds.chosen.

## Acceptance

- Distinguish dynamic music, silence, missing and playable resources. Resolve each request once on success, failure or cancellation. Ignore stale callbacks after stop.
- Bound one-shots and release failed slots. Report a bad ID once. Exercise invalid files, missing packs and a valid zone change.

## Validation

Headless Godot passed 60 checks in tests/audio_command_smoke.gd, 49 in tests/point_sounds_smoke.gd, 32 in tests/bed_player_smoke.gd and 10 in tests/music_player_smoke.gd.
The refusal case exercises the threaded KitLoad path. The zone test plays the Shire, keeps it through a missing track and changes to Angmar.

## Decisions and evidence

The dynamic music.zone placeholder stranded a pending command. A missing call can lose one of two slots. Repeated one-shots are unbounded.

## Handoff / resume

15 December 2026 CET · Reviewed on the audio paths shared with `1077bc3bf4`.
Sound chose four concurrent command one-shots to match the four loops. Each limit includes pending reads. A full pool refuses another start. Game shots retain their own priorities and limits.
The catalogue distinguishes dynamic zone music, silent entries, absent files and available recordings. Commands and world sounds can use an installed alternate take or a compatible fallback. A failed read releases its slot. A cancelled request ignores late completion. The engine warns once per failed ID and skips known bad resources for its lifetime.

Six closer missing loops suppressed the seventh valid loop on all three selections before the admission fix. All three now play it. The regression check also restores the loudest ID after six quieter recordings have filled the pool. Manual listening remains with the Sound plan.

The coordinator passed the independent sound.load architecture review at `55a0497644` and flagged an absent storm recording. Both the exposed and roofed weather checks failed. BedPlayer now selects the installed recording through SoundCatalogue.resolve when the layer loads. Both checks play rain on the expected bus. Sound owns the gate and handover.
