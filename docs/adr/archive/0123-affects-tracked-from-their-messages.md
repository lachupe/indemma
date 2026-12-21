# 0123 — Affects are tracked from their up, down and refresh messages; no invented durations
Status: superseded by 0470
Date: not recorded   Decided by: the user
Tags: mmapper, protocol, hud

## The user's words
Not quoted; recorded as the user's rule (date not recorded).

## Context
MUME does not say how long an affect lasts; `stat`'s "Affected by:" list gives names only. The user explained how the timer
systems they use with powwow and the mapper work.

## Decision
- Affect tracking uses a library of the messages each effect gives when it goes up, comes down or is refreshed (for armour,
  something like "you feel protected" / "you feel less protected").
- Each up and refresh is timestamped, each down clears it, and the client shows freshness: time since it went up or was last
  refreshed. No durations are looked for in the game's output and no countdowns are invented.
- The wording comes from the user's powwow logs. The library lives in MMapper and is published as structured events.

## Why
The game gives no durations; the messages are what players' own timers rely on.

## Consequences
Follows [0121](0121-mume-parsing-and-commands-live-in-mmapper.md).

## Sources
The session notes (date not recorded); docs/decisions/current-project-decisions.md "MUME boundary and durable state".
