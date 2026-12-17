---
id: "FIX.1159"
kind: "fix"
status: "needs-verification"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "c671946c8cf0 2026-12-15"
asked_user: "2026-12-16 c671946c8cf0 6e9e9d1102455a28 the user decided 2026-12-16: \"put all fixes and mapedits together to acceptance tool (board i guess), if there are rooms where I can see it\""
stage: "user"
branch: "fix/sound-pool-dec15"
---

# FIX.1159 — Sound: Protect tells and alerts from inaudible or lower priority effects
## Goal and scope

User, 15 December 2026, [Sound review and original request](../../../plan/sound.md)

> And then start fixing & implementing

Keep tells and alerts audible under pool pressure, including muted effects. Preserve the eight placed and four centred voices, Notify policy and cooldown limits. UI clicks remain expendable.

Fact and owner — sound.mix · SoundMix.levels and sound.world_source · ShotVoices.play.

## Acceptance

- Reject muted and out-of-range effects before reserving voices or cooldowns. Release effects on channel mute. Preserve silent test mode.
- Admit a tell or critical alert under effect saturation. Let a player cue displace a weaker instance of its ID within limits. Check Notify mute and the resulting bus.

## Validation

tests/fight_sounds_smoke.gd, tests/ui_sounds_smoke.gd, tests/sound_mix_smoke.gd.

## Decisions and evidence

Four muted effects consumed all centred slots and rejected a tell. Range is checked after allocation and a full ID can exclude the player's hit.

## Handoff / resume

15 December 2026 CET · Reviewed on the audio paths shared with `1077bc3bf4`.
ShotVoices uses SoundMix levels to reject inaudible requests and free muted channels.
NotifySounds and UiSounds mark tells and critical alerts as urgent. The pool compares urgency before rank
and keeps the existing limits. At an ID cap it can replace a weaker copy across the two pools.
The regression cases cover muted and saturated playback, actual Notify routing, distance and a player parry.
The combat audio smoke passed 106 checks. The combined gate passed and the fix landed in `0e9b5ae260`. Live listening remains open.
