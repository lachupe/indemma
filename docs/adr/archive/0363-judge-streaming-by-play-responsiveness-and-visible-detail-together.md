# 0363 — Judge streaming by play responsiveness and visible detail together
Status: superseded by 0463
Date: 2026-12-15   Decided by: the user
Tags: perf, input, streaming   Tickets: PERF.116, PERF.112

## The user's words

> Stutters while rendering mean my commands wont reach the game and games out wont reach me.

> If enemy players are in sight - much stricter.
> Simple mobsbfighting also strict

> Do not bother too much with testing, we probably need more tracing in the real release instead. Like tracing the number syou offered or even p3inting them on the screen up there with fps

## Decision

Judge scenery work in play alongside command handoff, output presentation, frame stalls and
the state of the scene. Record short intervals in the release client, including actual combat
signals, traffic, text volume and unfinished room work. A smooth frame with missing details
does not establish an improvement. A stationary character can be in danger.

PERF.116 adds local observations. PERF.112 will use them to evaluate how much time to lend
scenery. Prioritize active input, incoming text, fights with mobs and reported enemy players.
A quiet link alone cannot establish that the room is safe. Keep unknown observations distinct.

This decision leaves ADR 0325's current streaming allowance and the player's FPS setting in
force. It selects no new thresholds. See docs/current/performance.md for measurement boundaries.
