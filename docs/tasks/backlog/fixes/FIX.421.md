---
id: "FIX.421"
kind: "fix"
status: "done"
priority: "P3"
area: "ui/offline"
renamed_from: []
owner: "unassigned"
closed: "2026-11-27"
---

# FIX.421 — Offline: every movement goes through doors by default; door-blocking is a developer option
## Goal and scope

The user, 2026-11-09: "mgoto shall go through. I'd say even keys and other movements should go through in offline mode. If you
already coded this, may be make it an option one can enable in developer mode. Default - ignore doors for movement."
Offline, keys, typed steps, Navigator.follow_exit(), mgoto and room-search jumps all pass shut and locked doors by default. The
blocking FEAT.218 built (Navigator.door_shut() -> OfflineDoors.blocks()) becomes Developer › "Offline doors stop steps", off by
default. `open` and `close` still turn the leaf and change DoorState. mgoto and jumps never ask, even with the option on: they are jumps.

## Acceptance

- Default: an offline step through a shut door goes through.
- With the option on: the step is refused in MUME's words, as before.

## Validation

offline_doors_smoke; free_travel_smoke.

## Decisions and evidence

Left out of FEAT.218 (its Handoff notes it); ticketed by the coordinator's ask, 2026-11-09.

## Handoff / resume

Updated: 2026-11-09 CET
Commit: none
Implemented: Navigator.doors_block (false by default) gates door_shut(); Developer menu check "Offline doors stop steps" (main_menu.gd)
Validation: offline_doors_smoke (default passes; option on blocks)
Next action: land
Blockers / unverified: none
