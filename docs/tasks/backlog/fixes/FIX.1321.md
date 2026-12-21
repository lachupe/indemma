---
id: "FIX.1321"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "Coordinator"
verification: {"scenario": "Connect remains reachable after Escape"}
topic_plan: "self"
fast_check: "Dismiss and restore Connect without connecting"
deep_check: "Repeat after a nested dialog and verify selected profile"
implementers: ["01a29441-bbf4-7c72-bbb1-c6cbe8893473", "Coordinator"]
stage: "baking"
branch: "fix/shader-trace030"
worktree: "mume3d"
stage_note: "package last030"
assignment: {"session": "Coordinator", "name": "Coordinator", "machine": "archalpha", "worktree": "mume3d", "branch": "fix/shader-trace030", "started": "2026-12-21T10:28:14Z"}
---

# FIX.1321 — Restore the Connect window after Escape on the start screen
## Goal and scope

Omen via the user, board 4155f5f58209, 2026-12-21

> escape na launcher ekrane nazmesh - propadaet okoshko gde connect sdelat - a kak nazad vernut ne znaju

Pressing Escape hides the window with Connect. The tester could not bring it back. Identify whether this is in the launcher or in the client start screen.

## Acceptance

- After Escape the player can find and restore Connect without restarting or losing the selected profile.
- Escape still closes a subordinate dialog. Restoring the window does not initiate a connection.

## Validation

Exercise the start screen offline, including repeated Escape, reopening Connect and dismissing another dialog.

## Note 2026-12-21

User: About the launcher and escape - i think any dialog in game closes the same way. Even before the user is logged in or selected offline play and entered the game. You press escape and end up without any UI left.

## Note 2026-12-21

Astra independent review passed astra030esc2. Repeated Escape with Settings, loading and ready start options passed gd030start2 60 checks. Account menu, login, Windows and startup gd030esc passed. Offline entry and creation from MUME list gd030off3 34 passed, wizard 15 and profiles 392 passed. No live connection. Character selection now exposes Back to characters before play.
