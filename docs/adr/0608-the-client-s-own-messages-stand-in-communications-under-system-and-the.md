# 0608 — The client's own messages stand in Communications under System, and the dot is yellow for people and grey for the client
Status: accepted
Date: 2026-12-30   Decided by: the user
Tags: hud, log, windows, ui   Tickets: FEAT.770, FIX.1643

## Evidence
The user, 2026-12-30:
> No new messages at all - no dot [...] new messages - yellow dot. Only system message - gray dot.

> move all system messages from the log to this stream.

> Lost connection - on the screen, in the ping up right panel and in the connectivity icon up right panel. And add info to this new chat log

## Context
Since FIX.1643 the client's own words (`ui.tell()`: failures, results, data collection, position) showed on the line above the bars for
five seconds and stood in the Log as well, between the game's lines.

## Decision
- Those words stand in Communications under the channel System, with their time, and no longer in the Log. The line above the bars stays.
- One dot on the Communications button, in one place: none, yellow when anything was said, grey when only the client has something to tell.
- The answer to a `#` command the player gives stays in the Log and the Transcript: it shows nowhere else, so moving it would hide it.
- System is shown unless switched off. Switched off it gives no dot either.
- System messages have a store of their own, so they never push speech out, and they outlive a change of character.
- A lost connection is said on the screen, in the ping field, in the link mark and under System. There are two cases:
  - The network stops answering while MUME is connected: three pings in a row (about 20 seconds) without a reply after an earlier reply.
    The ping reads "no reply" in red, the link mark breaks and turns red, and a red line above the bars and under System says that the
    connection may be lost; the return of an answer is said too. A network that never let a ping through raises nothing.
  - The connection closes: the start window opens with the reason and the top strip is hidden with the rest of the game, as before; the
    reason now also stands under System, in red. One the player closed, and MUME closing after a rent or a quit, is told plainly.
  - The reason is the true one. The built-in core's link hands it over before the session state that says MUME is gone; before this every
    broken connection read "MUME closed the connection", in the start window too.
- System never decides where a quick reply goes: with Tells and System shown, a reply is still a tell.

## Why
The Log is for the game. A message missed on the line above the bars is found again by the grey dot.

## Consequences
- Changes where FIX.1643 put the words: System instead of the Log. The words of a player's own `#status` rule go with them.
- The yellow is the theme colour `partial` (yellow in every theme) and holds for the News dot too; the accent used before is blue in two
  themes and close to the grey in the third.
- The link's other lines (connecting, connected, an MMapper too old) stand in the Transcript only.
- The ping goes to MUME's web port, not to the game's own connection, so the words say "may be lost".

## Sources
FEAT.770, FIX.1643; `src/runtime/session/comms_feed.gd`, `src/runtime/hud/system_buttons.gd`, `src/runtime/session/link_quality.gd`.
