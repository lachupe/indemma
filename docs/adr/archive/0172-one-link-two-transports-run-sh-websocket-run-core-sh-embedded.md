# 0172 — One link, two transports: run.sh talks to a separate MMapper, run_core.sh to the core built in; no silent fallback
Status: superseded by 0470
Date: 2026-11-29   Decided by: the user via the coordinator
Tags: mmapper, protocol, architecture   Tickets: none (branch feat/core-link)

## The user's words
> Can we still connect to mmapper OR use internal lib?

> Add a second run script for the built in lib

(As the coordinator relayed them, 2026-11-29.)

## Context
ADR 0170 put MMapper's core into the game as a library and left open "the transport switch in `mume_link.gd`". The
embedded core existed beside the link (EmbeddedCore) with a copy of its dispatch, and the game still talked to a
separate MMapper over the WebSocket only.

## Decision
- One `MumeLink`, two transports (`LinkTransport`): `WebSocketTransport` (a separate MMapper or `mmapper-core`, the
  web export's only one) and `CoreTransport` (the `MumeCore` GDExtension with its own TLS socket to MUME). The parse,
  handshake, dispatch, state and signals exist once, in the link; nothing above it knows which transport runs.
- `./run.sh` keeps the WebSocket to a separate MMapper unless `--link=embedded` says otherwise; `./run_core.sh` is the
  same with `--link=embedded`. Without a flag the setting `"link"` in `user://map-loader.json` chooses, else the
  WebSocket. One start-log line says which transport and why.
- An embedded link asked for where the library does not load never falls back to the WebSocket: `run_core.sh` refuses
  to start without `native/bin/libmume_core.so`, and the game says why on the start-log line, the start window and Log in.
- The embedded core connects to MUME as MMapper does by default: `mume.org` 4242 with TLS required; `--mume-host=`,
  `--mume-port=` and `--mume-insecure` change it.

## Why
The user wants both: the built-in core for play and a separate MMapper still usable. A quiet fallback would hide which
one runs while the user tests the core.

## Consequences
- Refines 0170: the transport switch is done; EmbeddedCore is gone (its work is CoreTransport).
- The client keeps the user's Log rules (`user://log-rules.json`) and gives them to a fresh MMapper; the remembered
  login stays MMapper's, in memory while it runs (docs/current/session-and-protocol.md, "Two transports").
- Open: a menu entry for the setting; building the library for Windows and macOS (0170).

## Sources
src/runtime/session/link_transport.gd, core_transport.gd, link_choice.gd; run_core.sh; tests/link_transports_smoke.gd;
the coordinator's brief, 2026-11-29.
