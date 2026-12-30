# 0608 — The client's own messages stand in Communications under System, and the dot is yellow for people and grey for the client
Status: accepted
Date: 2026-12-30   Decided by: the user
Tags: hud, log, windows, ui   Tickets: FEAT.770, FIX.1643

## Evidence
The user, 2026-12-30:
> No new messages at all - no dot [...] new messages - yellow dot. Only system message - gray dot.

> move all system messages from the log to this stream.

## Context
Since FIX.1643 the client's own words (`ui.tell()`: failures, results, data collection, position) showed on the line above the bars for
five seconds and stood in the Log as well, between the game's lines.

## Decision
- Those words stand in Communications under the channel System, with their time, and no longer in the Log. The line above the bars stays.
- One dot on the Communications button, in one place: none, yellow when anything was said, grey when only the client has something to tell.
- The answer to a `#` command the player gives stays in the Log and the Transcript: it shows nowhere else, so moving it would hide it.
- System is shown unless switched off. Switched off it gives no dot either.
- System messages have a store of their own, so they never push speech out, and they outlive a change of character.
- System never decides where a quick reply goes: with Tells and System shown, a reply is still a tell.

## Why
The Log is for the game. A message missed on the line above the bars is found again by the grey dot.

## Consequences
- Changes where FIX.1643 put the words: System instead of the Log. The words of a player's own `#status` rule go with them.
- The yellow is the theme colour `partial` (yellow in every theme) and holds for the News dot too; the accent used before is blue in two
  themes and close to the grey in the third.
- Open: the link's lines (connected, lost, an MMapper too old) stand in the Transcript only.

## Sources
FEAT.770, FIX.1643; `src/runtime/session/comms_feed.gd`, `src/runtime/hud/system_buttons.gd`.
