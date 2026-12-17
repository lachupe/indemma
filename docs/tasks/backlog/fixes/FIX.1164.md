---
id: "FIX.1164"
kind: "fix"
status: "needs-verification"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "c671946c8cf0 2026-12-15"
asked_user: "2026-12-16 c671946c8cf0 6312ae3634d4f0f7 the user decided 2026-12-16: \"put all fixes and mapedits together to acceptance tool (board i guess), if there are rooms where I can see it\""
stage: "user"
branch: "fix/sound-pool-dec15"
---

# FIX.1164 — Sound: Cancel delayed voices and expire them on schedule
## Goal and scope

User, 15 December 2026, [Sound review and original request](../../../plan/sound.md)

> And then start fixing & implementing

Cancel before start, expire on time and reset cooldowns. Keep the existing maximum stagger and fade for playing voices.

Fact and owner — sound.world_source · ShotVoices.play and tick.

## Acceptance

- Cancel a waiting request immediately with no playback. Account for delay exactly once including a tick spanning start or expiry.
- Release pending and active shots and cooldowns at session reset. Preserve the normal fade and within-session cooldown.

## Validation

tests/fight_sounds_smoke.gd, tests/spell_shots_smoke.gd.

## Decisions and evidence

A cancelled delayed gather still started. Delay was added twice to the lifetime. Cooldowns survived session reset.

## Handoff / resume

15 December 2026 CET · Reviewed on the audio paths shared with `1077bc3bf4`.
ShotVoices schedules starts and deadlines on one clock. It drops a cancelled reservation immediately,
tracks cooldowns separately from pending voices and clears both on stop. New tests cross the start and end
in one tick, cancel a staggered gather and replace a pending lower-priority copy.
The combat audio smoke passed 106 checks. The combined gate passed and the fix landed in `0e9b5ae260`. Live listening remains open.
