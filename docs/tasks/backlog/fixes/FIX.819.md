---
id: "FIX.819"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "Release build"
---

# FIX.819 — Looting did not work (live, 2026-12-03)
## Goal and scope

The user, 2026-12-03 (exact words): "Looting something did not work." Before the crash of FIX.818. Read the session's
log (<storage>/crash-1203/godot-0053.log) for what was sent (get/loot from a corpse or the ground, the drag from the
ground or corpse cell) and MUME's answer; find whether the client sent the wrong command, nothing, or MUME refused.

## Acceptance

- Looting from a corpse, the ground and a container works from the inventory's ground/room side and by drag.

## Validation

A smoke for the rule, and the user's look online.

## Decisions and evidence

- Crash log and the session's lines: <storage>/crash-1203/godot-0053.log (main 932113188, 2026-12-03 00:53).

## Handoff / resume

Updated: 2026-12-03 CET
Commit: none
Implemented: none
Validation: none
Next action: read the log's lines before the crash; then reproduce with fed packages
Blockers / unverified: none
