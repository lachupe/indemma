# 0539 — For now every way into MUME waits until the shaders are ready
Status: accepted
Date: 2026-12-23   Decided by: the user (the items marked "ticket" by the session of PERF.18)
Tags: start-up, render, shaders, ui   Tickets: PERF.18

## Evidence
- 2026-12-23: "find a way to pre-compile all shader before normal player logs into the game."
- 2026-12-23, asked "should every way into MUME wait until the shaders are ready, including typing play NAME, MMapper's login and
  powwow?": "For now, yes"
- What the user was told with the question, not their words: one gate at the connection itself; the game does not connect to MUME until
  the shaders are ready, and shows how far it is; offline play stays open; on later starts, when the game knows the shaders are ready,
  the gate does not hold. "Offline play stays open" meant the gate does not hold it; the start window's own rule (item 3) was not
  mentioned to the user with that question.

## Context
Only the character window's Play and the login window's pass phrase waited (0209 item 3). A typed `play NAME`, a typed pass phrase and
MMapper's own login could put a character in the game while the shaders still compiled (0478 item 11).

## Decision
1. For now the game does not connect to MUME until the shaders are ready, whoever asks: Play online, a connect at the start, the menu,
   the inspector, a reconnect. MMapper logs in only once a client has taken its session, so its own login waits with it, and so does
   every line from a text client on the client port.
2. One gate, `SessionController.open_link()`, and one condition, `StartupWatch.holds_link()`: the one Play already uses
   (`ShaderWarmup.holds_play()`), and before the load has begun whether such a pass is going to come.
3. The connection gate never holds offline play, a run without the warm-up, a start proven warm by its stamp, or a pass that ended or
   gave up. Offline play itself is a different rule: the start window opens both Play buttons, Play offline too, only once loading and
   compiling are done (FIX.1262; `StartController.follow_loading()`), so during a cold start's compile Play offline is greyed out there.
   This item does not change that rule.
4. (ticket) Once a character has been in the game it never holds again in that run: a reconnect in play connects at once.
5. (ticket) A held connect is remembered and made by itself. Cancel, Play online in the menu again, or Play offline gives it up. The
   start window and one line in the text output say that it waits; a text client gets that line once.
6. (ticket) A start that found no map can be connected before a pass begins (a map loaded by hand). There no typed line goes to MUME
   until the pass is over; the line is refused with the reason.

## Why
A character must not stand in the world while its player still waits for the shaders.

## Consequences
- Revises 0478 item 11 (a typed `play NAME` and MMapper's own login are held now) and 0209 item 3 (logging in and the character list
  stayed usable during the wait; while the shaders compile they are not reachable now).
- "For now": to take it out, make `StartupWatch.holds_link()` answer false; Play and the login window keep their own wait (0209 item 3).
- Case 6 cannot hold a login MMapper has already made; its connection came before the pass.

## Sources
PERF.18; `src/runtime/app/startup_watch.gd`, `session_controller.gd`, `src/runtime/session/command_sink.gd`;
`tests/link_waits_smoke.gd`; docs/current/world-streaming.md.
