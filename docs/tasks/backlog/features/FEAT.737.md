---
id: "FEAT.737"
kind: "feature"
status: "open"
priority: "P1"
area: "feature"
renamed_from: []
owner: "C++ libraries and sync: finish and land"
verification: {"scenario": "With the setting on, a telnet client on this computer reads the terminal's text and its typed lines run as lines typed in the game; with it off nothing listens"}
worker_size: "large"
topic_plan: "self"
fast_check: "tests/client_port_smoke.gd"
deep_check: "A text client connected to a running game on the test machine against the stand-in MUME"
review: {"reviewer": "indemma-reviewer", "model": "claude-opus-5-6", "day": "2026-12-23", "sha": "d1bbf176707e", "verdict": "land", "check": ["inspector_smoke", "client_port_smoke"], "source": "fresh indemma-reviewer run in the C++ libraries session, 2026-12-23: slices 2 and 3, 02a683d69b then the fixes to d1bbf17670", "topic": {}, "recorded_by": "930ca363-2328-486c-9f19-35345df82498"}
implementers: ["930ca363-2328-486c-9f19-35345df82498", "C++ libraries and sync: finish and land"]
stage: "handed-over"
branch: "feat/client-port-tools-1223@d1bbf17670"
worktree: "cpp-libs-sync-67c3e0"
stage_note: "Slices 2 and 3 done: #drive and Indemma.Do beside the text, play_server.py over the client port, InspectorAttach with call file and protocol deleted. Whole stand-in session 12 of 12 through the new connection, landing gate 8 of 8 and 20 Python modules at d1bbf17670. The one thing gone is the on-screen sign that a session is attached; the terminal says it. Not tried: a real MUD client, the real MUME, Windows."
assignment: {"session": "930ca363-2328-486c-9f19-35345df82498", "name": "C++ libraries and sync: finish and land", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "cpp-libs-sync-67c3e0", "branch": "feat/client-port-tools-1223@d1bbf17670", "started": "2026-12-23T14:59:33Z"}
---

# FEAT.737 — Another client connects to the running game: MUME's text as the client shows it, typed lines and every client command

## Goal and scope

The user, 2026-12-23: "This inspector looks VERY much like normal connection of a client to the game. Get the feed with normal
mume output (post client), add additional tools in the built in client to debug and test. And we have a very much normal
connection the client would use. Would that be something we actually could do instead? No developer options, no limitations -
normal connection for normal client, which you can also use for deep debugging though the normal tools we offer." Then, on the
plan of that day (a port of the game, an ordinary setting "Let another client connect", this computer only, pass phrases never
shown): "Write and start implementing".

The game listens on a local port, as MMapper does. A text client reads what the terminal shows and types lines; a typed line
takes the path of the game's own command line.

Slices: (1) the port, the text, the typed lines, the setting. (2) What only the attached session can do today becomes commands:
a picture, a button, a key, hold and feed the link; an exact form of `#inspect`. (3) `tools/play_server.py join` uses the port;
the attached session, its call file and its own protocol (FEAT.720) are deleted.

Not included: MMapper's commands (FEAT.738); another computer than this one; more than one client at a time.
Decision: ADR 0534, which changes ADR 0470 items 4 and 14.

Fact and owner: new: client.port, `src/runtime/session/client_port.gd`; the branch adds the row

## Acceptance

- Off as shipped: nothing listens. On: the game listens on 127.0.0.1 alone, on the port of the setting (4242).
- The connected client reads MUME's text with its colours, prompts, and the client's own answers; a line it types runs as one
  typed in the game: client commands, aliases, `;`, steps.
- While MUME hides what is typed, the client is told to hide it too (telnet ECHO), the line goes as a pass phrase does, and it
  is in no answer and no record.
- A second client is refused with a line that says why. A port that is taken is said, and the game plays on.
- A web page cannot use the port: a connection that speaks HTTP is closed before a line of it runs.
- A connected client cannot switch Player scripts on.
- A client that stops reading is closed; the game never waits for it.
- After slice 3 no call file, token or second protocol is left, and nothing the attached session can do is lost.

## Validation

- `tests/client_port_smoke.gd`, `tests/architecture_smoke.gd`, `tests/menu_smoke.gd`
- Deep: a text client against a game on the stand-in MUME, on the test machine. Never on the edit machine.

## Independent review 2026-12-23 · e09a0b82de · indemma-reviewer (fresh agent)

- reviewer: indemma-reviewer (fresh agent)
- model: claude-opus-5-6
- day: 2026-12-23
- sha: e09a0b82de
- verdict: land
- check: client_port_smoke
- remaining: slices 2 and 3: commands for a picture, a button, a key, hold and feed, exact #inspect; join over the port; the attached session deleted
- source: review.md of 2026-12-23, second look at e09a0b82de
- recorded_by: 930ca363-2328-486c-9f19-35345df82498

## Note 2026-12-23

2026-12-23: slice 1 on feat/client-port-1223. Tried with a socket client on a game at the stand-in MUME: text, prompts, aliases, #print and _open pass; #script on is refused. A silent connection keeps the only slot, on purpose: a client may only watch. Next: slice 2.

## Independent review 2026-12-23 · e07f6d7d87 · indemma-reviewer (fresh agent)

- reviewer: indemma-reviewer (fresh agent)
- model: claude-opus-5-6
- day: 2026-12-23
- sha: e07f6d7d87
- verdict: land
- check: client_port_smoke
- remaining: slices 2 and 3: commands for a picture, a button, a key, hold and feed, exact #inspect; join over the port; the attached session deleted
- source: review.md of 2026-12-23, third look at e07f6d7d87
- recorded_by: 930ca363-2328-486c-9f19-35345df82498

## Independent review 2026-12-23 · d1bbf176707e · indemma-reviewer

- reviewer: indemma-reviewer
- model: claude-opus-5-6
- day: 2026-12-23
- sha: d1bbf176707e
- verdict: land
- check: inspector_smoke, client_port_smoke
- source: fresh indemma-reviewer run in the C++ libraries session, 2026-12-23: slices 2 and 3, 02a683d69b then the fixes to d1bbf17670
- recorded_by: 930ca363-2328-486c-9f19-35345df82498
