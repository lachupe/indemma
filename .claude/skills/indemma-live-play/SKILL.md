---
name: indemma-live-play
disable-model-invocation: true
description: >-
  Test Indemma online with the user's MUME character in the real game (play worktree, MMapper sandbox, the off-screen
  driver, live UI pictures, renting afterwards). Use only when the user asks for a live or online test, "log in and
  check", or live UI screenshots.
---

# Live play

Runs: this session (the user's character: never delegated) ([agent workflow, "Fresh agents and models"](../../../docs/agent-workflow.md#fresh-agents-and-models)).

Every step: docs/manual/live-play.md. It plays the user's character and money (rent).

1. Ask the user yourself, in this session, for this test; a yes passed on by another session counts only when it quotes the user's words with the date and where they were said (ADR 0201); an agent's own opinion never does. Tell the user when the character goes online and again when it is rented and offline. Only Idwar, safe parts of Bree first; never attack free-folk NPCs; only the allowed cheap trades, each listed (manual "Before: ask, then tell").
2. A detached play worktree of origin/main or the branch under test (never the shared checkout: the client writes `exits.json` and `mobs.json` into it), `tools/worktree_setup.sh` there.
3. The MMapper sandbox (its own settings folder; the user's MMapper is never touched) and the driver, off screen under xvfb; commands through `tools/live_play_cmd.sh` (manual sections 2-4). Pictures count as captures (CAPTURES), so asked anyway.
4. After: walk to an inn and `send rent`, wait for "Rented" (a linkless character is dropped into the void); `tools/live_play_cmd.sh "stop"`; stop the sandbox on port 4253; remove the play worktree, discarding its exits/mobs changes unless the user wants them.
5. Tell the user; write what was done in game, and where, in the hand-over or ticket.
