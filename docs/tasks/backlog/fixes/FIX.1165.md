---
id: "FIX.1165"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "78a04e820bde 2026-12-15"
closed: "2026-12-16"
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
Sound owns this test correction on the same branch as FIX.1162 (asset resolution). Its first gate recorded six engine errors despite passing assertions. Both tests read a freed window and the stinger mute test changed settings before its engine entered the tree and created the buses.
The fixtures now free the listener before its map window and camera dependencies. The stinger engine owns the point player and enters the tree before the mute checks. Production acoustics are unchanged.
Both scripts passed separately and together in one headless process with clean engine logs. Point sounds ran 49 checks and bed stingers ran 30.

## Closure on 2026-12-16

78a04e820b releases listeners before the engine and its map window, and creates the buses before mute checks. The recorded separate and combined headless runs passed 49 point and 30 stinger checks with clean logs. The earlier assertions alone missed the freed window. This covers fixture teardown only. Gameplay listening remains separate.
