# 0170 — MMapper becomes a headless core library inside the game; mume3d owns the map and rooms are keyed by MUME's server id
Status: superseded by 0470
Date: 2026-11-29   Decided by: the user
Tags: mmapper, protocol, architecture   Tickets: none yet

## The user's words
> We only need netowrking, out websocket, telnet, gmcp. Basically networking part and parsing part.
> Also remove the map loading, map functions, the whole map position syncing - only pass the mume server ID through.

> They should be mainly using the server ID. We might redo small portion of pandora position tracking, if needed. I do not trust the mmappers sync much anyways.
> Move all checks to server ID.

> Correct, map belongs to mume3d session

> I'd also remove any configuration and settings mmapper saves - this things need to come from our side

> Though, probably with the goal of keeping original mmapper and this stripped version in somewhat sync

> i think it makes sense to keep the connectivity with the standalone mmapper for those who want to connect to it with their own client. But this becomes optional too, i think.

> I do not mind being GPL as well. Lets do this

> For the web export we will revert to websocket and run backend somewhere else

## Context
MMapper (the fork's `mume3d` branch) ran as a separate GUI program: its map, path machine and position sync
told the client where the player was, and the client read MMapper's packages over a local WebSocket. A
stripped headless program, `mmapper-core` (MMapper branch `exp/core-backend`), keeps only the connection to
MUME, telnet and GMCP, the parsers and the package builders, and passes MUME's server room id through in
`MMapper.Map.Position`, `MMapper.Room.Contents` and `MMapper.Weather.Ground`.

## Decision
- MMapper keeps no map. mume3d owns the map; every room check in the client keys on MUME's server id
  (`serverId`), as ADR 0169 states in detail.
- MMapper keeps no settings: no settings file, nothing saved. The client stores what the user chooses (login,
  Log rules, options) and gives it to the core at runtime.
- The core becomes a library without its own I/O ("bytes in, packages out"), built on Qt Core only. In the
  desktop game it runs in process as a GDExtension node: Godot opens the connection to MUME and feeds the core;
  the core returns the text and the same `MMapper.*` packages (name and JSON object) the WebSocket carried. The
  protocol and its spec stay the same; only the transport changes.
- The standalone `mmapper-core` program stays, optional: a thin Qt Network wrapper around the same library with
  the telnet proxy port and the WebSocket server, for players with their own client.
- The Web export cannot load a native library: it keeps the WebSocket transport to a core running elsewhere.
- The stripped core stays mergeable with the original MMapper: delete whole files rather than rewrite kept
  ones, no moves or renames of upstream files.
- mume3d linking GPL-2.0-or-later code is accepted: the game's code is distributed under a GPL-compatible
  licence.

## Why
The user does not trust MMapper's position sync, and the map already lives in mume3d. In process there is no
port, no second program to start or stop and no socket round trip; Qt Core alone is cheap to ship on Linux,
Windows and macOS, while a Qt event loop and Qt Network (with OpenSSL) inside Godot would not be. Keeping Qt
Core rather than rewriting to plain C++ keeps the parsers mergeable with upstream.

## Consequences
- Builds on 0169 (rooms by server id). Supersedes 0009: MMapper no longer owns the grid or room graph; mume3d does.
- Refines 0121: MUME parsing and multi-step command handling stay in the core.
- MMapper's built-in `_` commands go; the client sends none.
- The Log's `outdoors` condition is gone from MMapper; the sun and weather lines always arrive ranked and the
  client judges outdoors from its own map.
- Open: a LICENSE for mume3d, and which assets (packs with redistribution limits) it covers; the transport
  switch in `mume_link.gd`; building the GDExtension for Windows and macOS (today only Linux x86_64 is built).

## Alternatives considered
- Qt with Qt Network and its own event loop in a thread inside the game: rejected (thread and shutdown
  handling, the macOS run loop, OpenSSL to ship).
- Rewriting the core in plain C++ now: rejected for now (about 28k lines of parsers and builders on QString and
  QRegularExpression; would end the sync with upstream). Possible later, file by file.
- Keeping only the separate process over a WebSocket: kept for the Web export and for other clients only.

## Sources
MMapper branch `exp/core-backend`, its `CORE-BACKEND.md`; mume3d branch `feat/server-id-rooms`; the user in the
session of 2026-11-29.
