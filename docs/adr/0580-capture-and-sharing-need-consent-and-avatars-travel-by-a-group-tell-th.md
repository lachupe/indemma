# 0580 — Capture and sharing need consent, and avatars travel by a group tell the player clicks
Status: accepted
Date: 2026-12-28   Decided by: the user
Tags: data, hud, protocol, settings   Tickets: FEAT.865, FEAT.866, FEAT.867

## Evidence
The user, 2026-12-28: "No consent given, no capture. If consent given, the icons offer a drop down on a click";
"If name, description etc differs ... we have to take the new data and push it"; "an introduce myself button and gtell recognition".

## Context
Capture ran for every player, and the auto-examine beside it, while the consent page spoke only of what is sent. No client knew
which avatar another player had chosen. Rooms MUME describes otherwise than the map were never collected.

## Decision
1. Without the data collection program's consent there is no capture, no auto-examine and no room comparison. The two icons
   then open the consent page; with consent a click opens a menu: on or off, a line, the kinds.
2. The consent page names everything collected, with examples, where it goes and who can read it. When the words change in
   substance (`FindsShare.TERMS`), who agreed before is asked once more.
3. A player's avatar is told by one group tell, sent only by a click on "Introduce myself". Other clients read it and check it
   against the race they know. No server, no note in the description, nothing sent by itself.
4. A room of a known server id whose name, description, area or terrain differs is collected and sent as a reviewed update.
   Exits of a room the map has are never compared; other spellings of the same characters are no difference.

## Why
Anybody can type such a greeting and choose a look; the user accepts that. Exits change with portals, digging and mazes.

## Consequences
Refines 0175: `rooms` joins items, exits and mobs as a reviewed store. The Worker must be deployed with it before a release
that sends it; until then it refuses such records.

## Sources
FEAT.865, FEAT.866, FEAT.867.
