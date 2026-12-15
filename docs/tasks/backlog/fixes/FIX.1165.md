---
id: "FIX.1165"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
---

# FIX.1165 — Sound: Tear down audio fixtures before their map contexts
## Goal and scope

User, 15 December 2026, [Sound review and original request](../../../plan/sound.md)

> And then start fixing & implementing

Free listeners before captured context and check engine logs. Change fixture lifetime only. Preserve production context checks.

Fact and owner — sound.acoustics · RoomAcoustics.class_of.

## Acceptance

- Dispose listening nodes before their captured map dependencies. Run each fixture alone and together.
- Require passing assertions and clean engine logs with no freed context access.

## Validation

tests/point_sounds_smoke.gd, tests/bed_stingers_smoke.gd.

## Decisions and evidence

Both scripts passed assertions while logging a freed MapWindow through Contexts.window. Bed stingers repeated in isolation. No gameplay failure established.

## Handoff / resume

15 December 2026 CET · Reviewed on the audio paths shared with `1077bc3bf4`.
Open for implementation. Next action for Sound is to reproduce the acceptance cases above in the named checks.
