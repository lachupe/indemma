# 0223 — No message from outside can break the engine, the game or the renderer
Status: accepted
Date: 2026-12-03   Decided by: the user (via the coordinator)
Tags: network, client, protocol, tests   Tickets: FIX.818, FIX.822

## The user's words
> Network has to run flawlessly.
> No unknown kind of message should be able to shake and break the engine, the game and the renderer

(Said after FIX.822, "Parse JSON failed" lines after picture uploads: "Please, fix it. Not just hide the message", and the crash of
2026-12-03 that took long to show, FIX.818.)

## Context
Bytes reach the game from MUME through MMapper (text, telnet, GMCP, `MMapper.*` packages; external or embedded core), from the uploads
and releases Workers, from the link probe and from the launcher's manifests. An answer that was not JSON spammed the player's console
(FIX.822). The audit of every input path is in `<storage>/net-robust-1203/AUDIT.md`.

## Decision
1. Each channel from outside has ONE decoder at its edge. It checks every message (kind, fields, types, sizes, encoding) before game
   code sees it, and hands on only typed, valid data.
2. An unknown kind, an unknown field, a wrong type, a missing field, a truncated, huge or malformed message is counted and dropped (or
   its known part kept) with at most one log line per kind. It never crashes, never leaves game state half-updated, never stalls a
   frame and never grows memory without bound.
3. A flood is limited and coalesced at the edge.
4. A fuzz test per decoder feeds random and malformed input headless and asserts no crash and no script error. A contract test forbids
   parsing or indexing network data outside the decoders.
5. A failure the player should know about (no connection, a server error) is a named state shown once, never a stack of errors.

## Why
The player's session must not depend on what a server, a proxy or a future protocol version sends.

## Consequences
- FIX.822's one reader for Worker answers is the first decoder under this rule.
- The decoders, fuzz tests and forbid come in tickets from the audit, owned by Release train (client, launcher, libs, MMapper).

## Sources
The coordinator's notes, 2026-12-03; FIX.818, FIX.822.
