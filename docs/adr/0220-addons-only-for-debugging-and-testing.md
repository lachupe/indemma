# 0220 — No addons in what the game runs or ships; a tool that helps debug or test may be added
Status: accepted
Date: 2026-12-02   Decided by: the user (via the coordinator)
Tags: tools, verify, release   Tickets: FEAT.460

## The user's words
> If that would help you to debug OR TEST - absolutely!

(The answer to the coordinator's question about the "no addons" rule, asked after "Would godot mcp be useful for you and development?"
and "Why?")

## Context
"Godot 4.7.2 (typed GDScript, Compatibility renderer, no addons)" stood in the project's first instructions file (2026-09-29) and was
copied into AGENTS.md, docs/current/architecture.md and the release plan. No reason was ever recorded. A session asked whether a Godot
MCP would help: most of its features (scene editing) do not fit a world built in code, but asking a running game read-only questions
would replace many one-off probe and capture runs, each of which loads the whole map.

## Decision
1. Nothing the game runs or ships is an addon: no `addons/` code in a release, no autoload or runtime system from a third party.
2. A tool that helps debug or test may be added: an editor plugin, a debug channel, a test helper. Three conditions:
   - it never ships: it is left out of every export and release pack;
   - no test, bake or gate needs the editor for it, so everything still runs headless;
   - any Godot it starts goes through `tools/godot_slot.sh`.
   Its reason is recorded in its ticket.
3. A tool decides nothing about the world: it reads, or it drives the game's own code (rooms, camera, pictures). A fact the player sees keeps its one owner
   (ADR 0212).

## Why
- Third-party runtime code drifts with Godot versions and would ship its code and licence to players.
- A second system beside the project's own would be what ADR 0212 removes.
- Debugging and testing gain from better tools, which neither of those reasons forbids.

## Consequences
- AGENTS.md's "no addons" becomes this rule.
- FEAT.460 (one capture session that drives the game: rooms, camera, pictures, and questions about who decided what) is the first
  such tool.
- A general Godot MCP is not adopted: its scene editing has nothing to edit here, and it would start Godots outside the slots.

## Sources
The coordinator's notes, 2026-12-02; AGENTS.md "Boundaries"; docs/current/architecture.md.
