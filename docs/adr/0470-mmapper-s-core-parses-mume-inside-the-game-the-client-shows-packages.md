# 0470 — MMapper's core parses MUME inside the game; the client shows packages
Status: accepted, revised in part by 0534
Date: 2026-12-21   Decided by: the user (source decisions 2026-09-30 to 2026-11-30)
Tags: mmapper, protocol, architecture, native, hud, repositories   Tickets: ARCH.8, FEAT.423, FEAT.427

Note: Accepted (merges seven accepted decisions; no new rule).

## Evidence
- "parsing and complex commands handling should be on mmappers shoulders." (0121)
- "Do not forget that any of mume output may be interrupted by pager." (0122)
- 2026-11-03: "We run the same version of mmapper, this is not really required" (0034)
- 2026-11-29: "We only need netowrking, out websocket, telnet, gmcp. Basically networking part and parsing part."; "Also
  remove the map loading, map functions, the whole map position syncing - only pass the mume server ID through."; "i think
  it makes sense to keep the connectivity with the standalone mmapper for those who want to connect to it with their own
  client. But this becomes optional too, i think."; "I do not mind being GPL as well." (0170)
- 2026-11-30: the MMapper-side libraries "should stay in mume3d-libs"; the wrapper: "I dont like double use of the name". (0188)

## Decision
**Who does what**
1. A fact MUME does not publish as a GMCP package is parsed in the core (`GameObserver`) and relayed as an `MMapper.*`
   package. The client does not parse game text. (from 0121) The player's line rules follow
   [0213](0213-one-line-engine-recognise-the-player-s-rules-destinations.md) and
   [0302](archive/0302-the-client-language-stays-powwow-form-one-line-engine-in-the-libraries.md).
2. The core owns conversations with MUME: command sequences that each wait for a reply, continuing or quitting the pager
   for a reply it asked for, and the MUME options the client relies on (`change viewer external` and similar). The client
   asks for an action and shows the outcome. When the player changes such a setting back, the core notices and falls
   back rather than break. (from 0121)
3. MMapper keeps no map and no settings: no settings file, nothing saved. Indemma owns the map. The client stores what the
   user chooses (login, Log rules, options) and gives it to the core at run time. (from 0170) The Log rules are
   `user://log-rules.json`; the remembered login stays in the core's memory while it runs. (from 0172)
4. MMapper's built-in `_` commands are gone; the client sends none. Sun and weather lines always arrive ranked, and the
   client judges outdoors from its own map. (from 0170)
5. There is one MMapper version. The client keeps no text reading "for an older MMapper": when a package replaces a text
   reading, the old reading is deleted in the same change or right after, not gated. (from 0034)

**Readers in the core**
6. Any reply may be cut by the pager (`*** Return: continue, b: back, r: redisplay, q: quit (73%) ***`). Every reader of a
   multi-line reply (shop lists, practice tables, trophies, help, `info`, boards, mail) recognises that line, keeps the
   reply open across it and knows whether it saw all of it. A client window never treats an unfinished reply as complete:
   it continues the pager (only while the client drives the session, and saying so) or shows what came, marked
   incomplete. No design assumes a reply arrives in one piece; the player's own
   pager settings change where it cuts. (from 0122)
7. Affects are tracked from a library of each effect's up, down and refresh messages, worded from the user's powwow logs,
   kept in the core and published as structured events. An up or refresh is timestamped, a down clears it, and the client
   shows the time since. No duration is looked for in the output and no countdown is invented. (from 0123)

**Libraries and transports**
8. The public repository indemma-libs (named mume3d-libs in 0188), GPL-2.0-or-later, holds libraries whose names start with "mume":
   `mumetext` (MUME's lines read into values), `mumeproto` (the protocol's messages), `mumesync` (the position sync) and `mumecore` (the
   core without GUI, I/O or threads: bytes in, packages out, Qt Core only). It names the MMapper commit the core was taken from; MMapper
   fixes that matter to the core are carried over by hand. The GUI mapper takes `mumetext` and `mumeproto` as a submodule, keeps only its
   adapters and WebSocket server, and merges upstream as before. (from 0188, 0170)
9. The game's own extensions stay in its `native/`. The core's wrapper is `mumecore_godot` (`libmumecore_godot`, class
   `MumeCoreGodot`); it links the four libraries statically, so a release ships one core library. (from 0188)
10. One `MumeLink`, two transports (`LinkTransport`): `WebSocketTransport` (a separate MMapper or the standalone core program, and
    the web export's only one, since the web cannot load a native library) and `CoreTransport` (the built-in core with its
    own TLS socket). Parse, handshake, dispatch, state and signals exist once, in the link; nothing above it knows which
    transport runs. Packages and protocol are the same on both. (from 0172, 0170)
11. `./run.sh` uses the WebSocket unless `--link=embedded`; `./run_core.sh` is the same with `--link=embedded`. Without a
    flag, `"link"` in `user://map-loader.json` chooses, else the WebSocket. One start-log line says which and why. (from 0172)
12. An embedded link never falls back to the WebSocket where the library does not load: `run_core.sh` refuses to start, and
    the game says why on the start-log line, the start window and Log in. (from 0172)
13. The built-in core connects to `mume.org` 4242 with TLS required; `--mume-host=`, `--mume-port=` and `--mume-insecure`
    change it. (from 0172)
14. The standalone core program (telnet proxy port, WebSocket server) stays, optional, for players with their own
    client. (from 0170)
15. The game links GPL-2.0-or-later code, so its code is under a GPL-compatible licence. (from 0170)

## Why
One copy of every game line and message serves both builds, two paths side by side drift, and a quiet fallback would hide
which core runs. In process there is no port, no second program and no round trip.

## Consequences
- Which room the player stands in: ADR 0473. The link's thread and its place in the frame: ADR 0463.
- A separate proxy service between MUME and the client was weighed and deferred, not rejected; MMapper changes are proposed first. (from 0121)
- Rejected: Qt Network with its own event loop inside the game. Rewriting the core in plain C++: not for now, possible later, file by
  file. (from 0170)

## Replaces
- 0034: all carried (5).
- 0121: all carried (1, 2, the proxy note). Its line on client-side gags pointed to archived 0001; 0213 and 0302 hold it.
- 0122: all carried (6). 0123: all carried (7).
- 0170: carried in 1, 3, 4, 8, 10, 14, 15; the server-id rule goes to ADR 0473. Dropped: "the stripped core stays
  mergeable with the original MMapper: delete whole files, no moves" (0188 moved the core out of MMapper and carries fixes
  by hand); the open points on the transport switch (done, 0172), the licence file (LICENSE exists) and the Windows and
  macOS builds (done, 0189 and 0278).
- 0172: carried in 3, 10-13. Dropped: "EmbeddedCore is gone" (done); the library name `libmume_core.so` (renamed, 0188); the open menu entry for the
  setting (built: `connection_page.gd`).
- 0188: carried in 8, 9. Dropped: the freeze of `exp/core-backend` and the ticket's tool steps (done).

## Sources
ADRs 0034, 0121, 0122, 0123, 0170, 0172, 0188; the MMapper frontend protocol spec; `native/README.md`.
