---
id: "FIX.1160"
kind: "fix"
status: "needs-verification"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "aedfa8c5b353 2026-12-15"
asked_user: "2026-12-16 aedfa8c5b353 869ef8ed7d503971 the user decided 2026-12-16: \"put all fixes and mapedits together to acceptance tool (board i guess), if there are rooms where I can see it\""
stage: "user"
branch: "fix/sound-reactions-dec15"
---

# FIX.1160 — Sound: Route reaction sounds once per incoming message
## Goal and scope

User, 15 December 2026, [Sound review and original request](../../../plan/sound.md)

> And then start fixing & implementing

> Continue, land you work

Connect FEAT.456 line verdicts to a single notification decision. FEAT.456 line rules and ADRs 0213 and 0272. Keep explicit #audio actions independent. Coordinate bridge changes with the shared library.

Fact and owner — log.line_fate · LineFates and sound.world_source · NotifySounds.

## Acceptance

- Carry inherited, explicit and silent choices through the bridge. Apply policy once to a tell and its duplicate.
- Two distinct rapid tells remain distinct. Redraw and replay of history stay silent. Verify the selected ID and bus.

## Validation

tests/line_fates_smoke.gd, tests/last_teller_smoke.gd, tests/audio_command_smoke.gd,
tests/log_hookup_smoke.gd, tests/important_log_smoke.gd and tests/fight_sounds_smoke.gd.

## Decisions and evidence

The verdict for #reaction comm.tell sound=ui.alert reaches ImportantLog. Before this change only the separate tell route played.

## Handoff / resume

15 December 2026 CET · Reviewed on the audio paths shared with `1077bc3bf4`.
The existing native bridge exposes the winning fields in decisions. LineFates reads that evidence
to distinguish an omitted sound from explicit silence. Structured tells use the native kind result
without counting another rule hit. Incoming Log events are independent of their visibility.
LastTeller pairs copies across transports for two seconds using the sender, kind and content.
NotifySounds selects the replacement once, on Notify. Looping assets are excluded. Explicit audio
actions, reply history and gameplay sounds retain their own paths.
Standalone checks passed with the native line engine (71 checks) and an offline link in the
game scene (45 checks). Next action is the branch gate and coordinator handoff.
Live listening remains open, including the pairing window under network delay.
