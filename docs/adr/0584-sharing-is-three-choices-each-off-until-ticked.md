# 0584 — Sharing is three choices, each off until ticked
Status: accepted
Date: 2026-12-28   Decided by: the user (three choices, a plainer page); the session (off until ticked, told to the user)
Tags: data, hud, settings   Tickets: FEAT.880, FIX.2224

## Evidence
The user, 2026-12-28: "May be we need a split choice, what they want to share and what not?"; "Explain it clearly - what is collected, what may be sent."

## Context
One consent (0580) covered finds, tickets and the avatar (0581), so a player who only wanted to report a bug also gave the rest.
The objects examined included notice boards, corpses, linkless players and what lay in chests.

## Decision
1. Three choices: what I discover (creatures, objects, exits, items, rooms), my tickets and bug reports, my avatar. Each is off until
   ticked and works alone. Share everything and Share nothing are one click each, in the same weight.
2. A choice taken back deletes what still waits of its kind; the avatar is taken off the server; the contact goes with tickets.
3. The auto-examine and the room comparison follow the first choice. The local capture, never sent, is allowed while anything is shared.
4. A performance report stays outside: it goes when confirmed, whatever is ticked.
5. An examined thing is kept only by its own looks (`ThingWords`): nothing of players, corpses, the living or boards, and of a container
   not what lies in it. The review tool drops the same from older clients.

## Why
A choice is only one if it can be made part by part. The names and words of others are not the player's to give.

## Consequences
Refines 0580 (one consent) and 0581 (opting out). `FindsShare.TERMS` is 5: everybody is asked once more.

## Sources
FEAT.880, FIX.2224.
