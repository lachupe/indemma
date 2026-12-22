---
name: indemma-live-play
disable-model-invocation: true
description: >-
  Test Indemma in a whole session: the interface and the talk with MUME. Against the stand-in MUME, which needs nobody, or
  online with the user's character while the user watches. Use for "test the client end to end", "check the login", a live or
  online test, "log in and check", or live UI screenshots.
---

# Play tests

Runs: this session (the user's character: never delegated) ([agent workflow, "Fresh agents and models"](../../../docs/agent-workflow.md#fresh-agents-and-models)).

Every step: docs/manual/live-play.md. The tool: `tools/play_server.py` (or the MCP server `indemma-play`).

1. Use the stand-in for whatever it can show: `tools/play_server.py check [PLAN]`, or `start` and `do`. It needs no permission; pictures
   count as captures (CAPTURES).
2. The real MUME only where the stand-in cannot answer the question. MUME forbids a character that acts without its player, so
   ask the user for this test in this session (a yes passed on counts only when quoted, ADR 0201) and for them to stay.
   Only the user runs `attend`; never run it, imitate a terminal for it or write its file.
3. Only Idwar, safe parts of Bree first; never attack free-folk NPCs. Tell the user when the character goes online and again
   when it is rented and offline.
4. Write a test as a plan in `tools/play_tests/` (what it asks, what it touches, its steps) and show it before a live run. The user
   watches the log on the status board (`/play`) or with `tools/play_server.py log`.
5. End at an inn: `do "send rent" "expect Account>" "stop"`. Write what was done in game, and where, in the hand-over or ticket.
