---
id: "FEAT.460"
kind: "feature"
status: "open"
priority: "P1"
area: "feature"
renamed_from: []
owner: "unassigned"
---

# FEAT.460 — One capture session drives the game: go to a room, set the camera, take pictures, and answer who decided what
## Goal and scope

The user, 2026-12-02: "If that would help you to debug OR TEST - absolutely!" (ADR 0220), then: "Actually why only read only debug
channel? Tou could use this channel to setup camera, move to room number, take screenshots and close tickets!"

Most of the channel exists: the capture console (FEAT.355, tools/capture_console.gd, tools/lib/capture_console.gd) boots the game
off-screen once and takes commands from an inbox (`--capture-inbox=DIR`, NNN.cmd / NNN.reply): go to a room, camera, #shot.
verify_tickets.py capture runs on it. Missing:
1. Questions in the same inbox: a room's built nodes, a node's record (side piece, front row, way record) and the registry owner
   (docs/contracts/facts.json) of the fact it draws, as JSON replies.
2. One open session: the coordinator keeps one capture Godot (through tools/godot_slot.sh, one at a time, never during a package)
   open between packages; sessions and the verifier send retakes and questions to it instead of booting a Godot per run.
   `tools/capture_session.py start|ask|shot|stop` (name to settle) is the one client.
3. One driver: the one-off capture scripts in tools/ (hud, sky, login, keeper spot, room card ... about 20 *_capture.gd) become
   command scripts for the console, or are deleted; a registry row `capture.driver` with a forbid on new SceneTree capture runners.
4. Tickets: the pictures feed `verify_tickets.py judge` and `apply` as today; a ticket still reaches the user only through a
   verifier's pass, and closes only by the user's Done on the acceptance page (AGENTS.md "Integrate").

Out of scope: changing the world through the channel (map edits stay records); shipping it (ADR 0220: never in a release).

## Acceptance

- A retake of one room's views from an open session in seconds, not a map load.
- Questions answered as JSON for any room, checked against the baked records by a smoke.
- verify_tickets capture and the coordinator's picture slot use the open session.
- No *_capture.gd boots its own world any more (the forbid at 0).

## Validation

A smoke that opens a session, asks three rooms, takes two views and checks the replies; capture_diff.py on a view taken by the old
runner and by the session.

## Decisions and evidence

- ADR 0220 (tools that help debug or test may be added; nothing the game ships is an addon).
- Priority P1: pictures are the step that limits how many landed fixes reach the user each night (goal 1, docs/plan/goals.md).
- Price: about one session day for 1, 2 and 4; the move of the one-off scripts (3) a second day, as its own slice.

## Handoff / resume

Updated: 2026-12-02
Commit: none
Implemented: nothing yet (filed by the coordinator after ADR 0220)
Validation: none
Next action: none until the current goals allow; then price it and assign one session
Blockers / unverified: none
