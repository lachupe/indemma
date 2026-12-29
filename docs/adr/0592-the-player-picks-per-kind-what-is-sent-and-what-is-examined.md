# 0592 — The player picks per kind what is sent and what is examined
Status: accepted
Date: 2026-12-29   Decided by: the user (the switches, where they stand, examining off); the session (how the switches depend on each other)
Tags: data, hud, settings   Tickets: FEAT.880

## Evidence
The user, 2026-12-29: "better keep automatic examine off, until the player decides to turn it on. Probably present the full switches in
consent window first, in settings for later, incuding consent And in the clickable toggles in the right upper corner."; "sending the data
on / off and examine on / off for each too?"; rooms "no need to auto examine"; exits "shall we just get rid of it? I mean looking in every
direction or examining every direction. Keep this one off for sure."; items, mobs, objects: "both toggles".

## Context
0584 made what the player discovers one choice, and ticking it also started the examining, of every kind and along every exit.

## Decision
1. A Send switch each for rooms, exits, items, creatures and objects, beside tickets and the avatar. An Examine switch each for
   items, creatures and objects. All are off until ticked.
2. Indemma never looks along an exit by itself; the code is removed. A look the player types is still filed, and sent if exits are.
3. Examine needs Send for the same kind; Send taken back takes its Examine back, and Send on again leaves it off. `#collect on` brings back only kinds the player ticked. Share everything ticks every Send and no Examine. Share nothing turns both off.
4. The switches stand on the program's page and in the guide, in Settings › Profiles & Data, and in the menu of the eye at the top
   right. While nothing is shared, a switch opens the page first, so nobody agrees without the words.
5. Settings saved before this examine nothing: their switches were on as shipped, not chosen.

## Why
Commands sent in the player's name are the player's to allow, kind by kind.

## Consequences
Refines 0584: its first choice is five, and its point 3 no longer starts the examining. Fewer exit descriptions arrive.

## Sources
FEAT.880.
