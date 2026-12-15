---
id: "FIX.1160"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
---

# FIX.1160 — Sound: Route reaction sounds once per incoming message
## Goal and scope

User, 15 December 2026, [Sound review and original request](../../../plan/sound.md)

> And then start fixing & implementing

Connect FEAT.456 line verdicts to a single notification decision. FEAT.456 line rules and ADRs 0213 and 0272. Keep explicit #audio actions independent. Coordinate bridge changes with the shared library.

Fact and owner — log.line_fate · LineFates and sound.world_source · NotifySounds.

## Acceptance

- Carry inherited, explicit and silent choices through the bridge. Apply policy once to a tell and its duplicate.
- Two distinct rapid tells remain distinct. Redraw and replay of history stay silent. Verify the selected ID and bus.

## Validation

tests/line_fates_smoke.gd, tests/last_teller_smoke.gd, tests/audio_command_smoke.gd.

## Decisions and evidence

The verdict for #reaction comm.tell sound=ui.alert reaches ImportantLog. Only the separate tell route plays.

## Handoff / resume

15 December 2026 CET · Reviewed on the audio paths shared with `1077bc3bf4`.
Open for implementation. Next action for Sound is to reproduce the acceptance cases above in the named checks.
