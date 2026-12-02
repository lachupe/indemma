---
id: "FEAT.460"
kind: "feature"
status: "open"
priority: "P3"
area: "feature"
renamed_from: []
owner: "unassigned"
---

# FEAT.460 — A read-only debug channel: ask a running game what a room holds and who decided it
## Goal and scope

The user, 2026-12-02: "If that would help you to debug OR TEST - absolutely!" (ADR 0220, after "Would godot mcp be useful for you
and development?").

Today a session that asks "why does this house stand here", "which rule chose this wall" or "what does room 21446 hold" writes a probe
script and runs it headless, and each run loads the whole map again. Instead, a game started through `tools/godot_slot.sh` (headless or
off-screen), with a flag, answers read-only questions over a local port: a room's built nodes, a node's record (its side piece, front
row, way record), and the registry owner (docs/contracts/facts.json) of the fact it draws. One small client in tools/ asks and prints
JSON, for sessions and tests.

Out of scope: editing anything; a general Godot MCP or an editor plugin (ADR 0220: scene editing has nothing to edit here); shipping
it: the channel is left out of every release.

## Acceptance

- `tools/ask_game.py ROOM` (name to settle) answers from a running game in well under a map load, for any room.
- Off by default; on only by the flag; bound to 127.0.0.1; never in a release pack (a release check).
- Read-only: a test shows no request changes the world.

## Validation

A smoke that starts the game with the flag, asks three rooms and checks the answers against the baked records.

## Decisions and evidence

- ADR 0220 (tools that help debug or test may be added; nothing the game ships is an addon).
- Price: about one session day, after the current goals (docs/plan/goals.md).

## Handoff / resume

Updated: 2026-12-02
Commit: none
Implemented: nothing yet (filed by the coordinator after ADR 0220)
Validation: none
Next action: none until the current goals allow; then price it and assign one session
Blockers / unverified: none
