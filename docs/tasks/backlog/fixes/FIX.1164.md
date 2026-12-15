---
id: "FIX.1164"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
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
Open for implementation. Next action for Sound is to reproduce the acceptance cases above in the named checks.
