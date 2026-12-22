# 0156 — An #action may send to MUME; the Gags are #gag actions
Status: superseded by 0481
Date: 2026-11-28   Decided by: the user (2026-11-28, asked by the session that briefed FEAT.368)
Tags: ui, input, log   Tickets: FEAT.368

## The user's words
> an #action may also send to MUME

(as in powwow: an auto-reply, or opening a door when a line says so.) Keeping within MUME's rules is the player's call.

## Context
FEAT.368 adds powwow's `#action [>label] PATTERN={COMMANDS}` to the client language (ADR 0148). The project's rule
until then was "nothing is sent without the player's press" (item 10 of the Contracts in docs/current/hud-and-input.md), which
would have left an action able only to show, set variables and print. The Gags of FEAT.34 (gags.txt, ADR 0001) were a
second line-matching system beside it.

## Decision
- The user decided that an `#action` may send to MUME. The player's own actions (in their Core or Character rules) may
  send commands to MUME when a line matches; staying within MUME's rules (its policy on triggers and automation) is
  the player's call, not the client's.
- Shipped actions (any the client brings, such as heard group calls shown in the banner zone) only show and never send.
- Everything else still waits for the player's press: the client sends nothing on its own, and refusals come from MUME,
  not from client prediction.
- Every action run is bounded as an alias is (MAX_DEPTH, MAX_COMMANDS, MAX_TEXT); an action never hears the player's
  own echoed command nor a line produced while a command runs, and one that fires more than FIRE_LIMIT times in
  FIRE_WINDOW_S is switched off for the session (a loop through MUME).
- `#gag PATTERN` is an action that keeps the line out of the Log (the Transcript keeps every line); the Gag list of
  FEAT.34 (gags.txt) is migrated into `#gag` lines once and its path removed: one system.

## Why
The user wants "aliases, actions / gags, bindings" covered well, as powwow does (2026-11-27), and an action that can
only print is not powwow's action.

## Consequences
- Contract 10 of docs/current/hud-and-input.md reads: nothing is sent without the player's press or the player's own
  action.
- ADR 0001 is superseded for the Gags: they are matched as powwow patterns in CommandEngine (GDScript), not by the C++
  index. The C++ index stays for the Highlights (highlights.txt), which keep FEAT.34's rule syntax for their colour
  conditions and marked parts.
- A colour-conditioned or `re:` Gag cannot be written as a powwow pattern; the migration keeps such a rule as a
  comment line in actions.txt.

## Sources
FEAT.368; docs/tasks/client-language/spec.md ("Actions, gags and output zones"); src/runtime/hud/command_engine.gd;
src/runtime/hud/action_pattern.gd; the powwow 1.2 manual (#action).
