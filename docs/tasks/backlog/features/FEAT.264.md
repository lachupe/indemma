---
id: "FEAT.264"
kind: "feature"
status: "done"
priority: "P3"
area: "feature"
renamed_from: []
owner: "unassigned"
user_word: {"quote": "close", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25 (pasted props, figures, light, map, client list)", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# FEAT.264 — Live-play driver: modifier chords, right click, GMCP log, sent lines
## Goal and scope

The live-play driver (tools/live_play_driver.gd) could not test four things in the 2026-11-12 live checks (`storage-notes/live-checks-2026-11-12/NOTES.md`, arch):
- `key A B ...` presses keys one after another without modifier flags: a chord such as Ctrl+Shift+Esc never reaches the game as one.
- No right click: Consider (FEAT.58) and the room menu cannot be reached.
- No GMCP log: whether Room.Info / Room.Chars came (FEAT.195's people missing after the void) cannot be read.
- events.log records the typed lines, not the lines the client sent after aliases.
Also: verify playing a copied profile in the sandbox (`--profile=<name>` instead of `--no-profile`, FIX.472) so the character's aliases load.
Not built in fix/live-windows-1112 (filed only).

## Acceptance

- `key` sends modifiers as flags on the chord's key (Ctrl+Shift+Esc opens the Keys tab).
- `rclick X Y` (or `click X Y right`) makes a real right click.
- A switch writes GMCP package names (and payloads without account data) to events.log.
- Sent lines (after alias expansion) are logged, marked apart from typed lines.
- The manual's profile route is tried and written down.

## Validation

A driver run on arch off-screen against the sandbox, with the user's yes for a live session.

## Decisions and evidence

None yet.

## Handoff / resume

Updated: 2026-11-12, filed by the ThinkPad live-windows worker
Commit: none
Implemented: nothing
Validation: none
Next action: pick up, set owner
Blockers / unverified: needs a live session (the user's yes)

## Refresh 2026-12-22

The right click exists (`rclick` in tools/live_play_driver.gd). Left: modifier chords, the GMCP log, the sent lines.

## Closed by the user, 2026-12-25

> close

Source: in chat to Orga Small, 2026-12-25 (pasted props, figures, light, map, client list). Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
